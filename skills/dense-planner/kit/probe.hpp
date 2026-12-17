#pragma once

// Counters, sampled spans and a background drain, for a project with no
// profiler of its own. C++20, no dependencies.
//
//   static probe::Site DRAWS("draws");          // one for each thing measured
//   probe::Count(DRAWS, batch.size());          // exact, no clock
//   { probe::Span span(SOLVE); Solve(); }       // counted always, timed 1 in N
//   probe::Collector collector("run.jsonl");    // switches on, one line a tick
//
// Put them at dispatch points (scheduler, job pool, upload, packet write), so
// each system is measured without code of its own.
//
// Off, a call is one relaxed load. On, a thread writes only its own memory: a
// count is an add, a timed span two clock readings and a 16 byte record. Sums,
// text and the file belong to the collector's thread. A full ring drops the
// record and counts it; nothing waits. Read the output to report, never to
// steer the program.
//
// Times are sums over threads. `est_ms` is an estimate where `every` is over 1.

#include <algorithm>
#include <array>
#include <atomic>
#include <chrono>
#include <condition_variable>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <memory>
#include <mutex>
#include <string>
#include <thread>
#include <vector>

#if defined(__linux__)
#include <sys/resource.h>
#include <sys/syscall.h>
#include <unistd.h>
#endif

namespace probe {

	inline constexpr size_t MAXIMUM_SITES = 512;
	// Records a thread can hold between two drains. A power of two.
	inline constexpr size_t RING_RECORDS = 1 << 14;
	// Timed spans a second and site before the collector samples it more thinly.
	inline constexpr double TIMED_PER_SECOND = 4000;

	inline std::atomic<bool> Enabled{false};

	inline uint64_t Now() {
		return static_cast<uint64_t>(std::chrono::steady_clock::now().time_since_epoch() / std::chrono::nanoseconds(1));
	}

	// One timed span. `Every` is the sampling factor it was taken under, so a
	// later change of rate cannot falsify it.
	struct Record {
		uint64_t Start;
		uint32_t Nanoseconds;
		uint16_t Site;
		uint16_t Every;
	};

	// A named thing to measure. Make it static: it is never removed.
	class Site {
	  public:
		// @param fixed Times every span, for frame-level work that must be complete.
		explicit Site(const char *name, bool fixed = false) : Name(name), Fixed(fixed) {
			const size_t index = Total().fetch_add(1);
			if (index >= MAXIMUM_SITES) std::abort();
			Index = static_cast<uint16_t>(index);
			All()[index].store(this, std::memory_order_release);
		}

		static std::atomic<size_t> &Total() {
			static std::atomic<size_t> total{0};
			return total;
		}
		static std::array<std::atomic<Site *>, MAXIMUM_SITES> &All() {
			static std::array<std::atomic<Site *>, MAXIMUM_SITES> sites{};
			return sites;
		}

		const char *Name;
		bool Fixed;
		uint16_t Index = 0;
		// Times one span in this many, a power of two. The collector sets it.
		std::atomic<uint16_t> Every{1};
	};

	// What one thread wrote. Only that thread writes `Counts`, `Head` and the
	// slots outside `Tail..Head`; only the collector moves `Tail`. The two ends sit
	// on cache lines of their own, or the threads slow each other down.
	struct alignas(128) ThreadLog {
		std::atomic<uint64_t> Head{0};
		uint64_t SeenTail = 0;
		uint32_t Random = 0x9E3779B9u;
		std::atomic<uint64_t> Dropped{0};
		std::array<std::atomic<uint64_t>, MAXIMUM_SITES> Counts{};
		std::array<Record, RING_RECORDS> Ring;
		alignas(128) std::atomic<uint64_t> Tail{0};

		// An add by the only writer needs no locked instruction.
		static void Add(std::atomic<uint64_t> &to, uint64_t amount) {
			to.store(to.load(std::memory_order_relaxed) + amount, std::memory_order_relaxed);
		}

		void Push(const Record &record) {
			const uint64_t head = Head.load(std::memory_order_relaxed);
			if (head - SeenTail >= RING_RECORDS) {
				SeenTail = Tail.load(std::memory_order_acquire);
				if (head - SeenTail >= RING_RECORDS) return Add(Dropped, 1);
			}
			Ring[head % RING_RECORDS] = record;
			Head.store(head + 1, std::memory_order_release);
		}

		// Whether this span is the one in `every` to time. Random, since a fixed
		// step can fall in with a pattern in the program.
		bool Picks(uint16_t every) {
			if (every <= 1) return true;
			Random ^= Random << 13;
			Random ^= Random >> 17;
			Random ^= Random << 5;
			// The high bits of a product: the generator's own low bits are uneven.
			return ((Random * 0x9E3779BBu) >> 16 & (every - 1u)) == 0;
		}
	};

	struct Registry {
		std::mutex Lock;
		std::vector<std::unique_ptr<ThreadLog>> Logs;
		static Registry &Get() {
			static Registry registry;
			return registry;
		}
	};

	// The calling thread's log, made on its first use. It outlives the thread, so
	// the last records are still drained.
	inline ThreadLog &Local() {
		thread_local ThreadLog *log = [] {
			auto made = std::make_unique<ThreadLog>();
			Registry &registry = Registry::Get();
			const std::lock_guard guard(registry.Lock);
			made->Random += static_cast<uint32_t>(registry.Logs.size()) * 0x6C8E9CF5u;
			registry.Logs.push_back(std::move(made));
			return registry.Logs.back().get();
		}();
		return *log;
	}

	inline void Count(const Site &site, uint64_t amount = 1) {
		if (Enabled.load(std::memory_order_relaxed)) ThreadLog::Add(Local().Counts[site.Index], amount);
	}

	class Span {
	  public:
		explicit Span(const Site &site) {
			if (!Enabled.load(std::memory_order_relaxed)) return;
			ThreadLog &log = Local();
			ThreadLog::Add(log.Counts[site.Index], 1);
			const uint16_t every = site.Every.load(std::memory_order_relaxed);
			if (!log.Picks(every)) return;
			Log = &log;
			Taken = {Now(), 0, site.Index, every};
		}
		~Span() {
			if (!Log) return;
			Taken.Nanoseconds = static_cast<uint32_t>(std::min<uint64_t>(Now() - Taken.Start, UINT32_MAX));
			Log->Push(Taken);
		}
		Span(const Span &) = delete;
		Span &operator=(const Span &) = delete;

	  private:
		ThreadLog *Log = nullptr;
		Record Taken{};
	};

	// What one site did since the last drain.
	struct Sum {
		uint64_t Count = 0;
		uint64_t Timed = 0;
		double EstimatedNanoseconds = 0;
		uint64_t LongestNanoseconds = 0;
	};

	// Drains every thread's log. One caller at a time: the collector, or a test
	// that wants its numbers now.
	class Reader {
	  public:
		uint64_t Dropped = 0;

		std::vector<Sum> Drain() {
			std::vector<Sum> sums(std::min(Site::Total().load(), MAXIMUM_SITES));
			Registry &registry = Registry::Get();
			const std::lock_guard guard(registry.Lock);
			Seen.resize(registry.Logs.size());
			for (size_t index = 0; index < registry.Logs.size(); index++) {
				ThreadLog &log = *registry.Logs[index];
				Last &last = Seen[index];
				const uint64_t head = log.Head.load(std::memory_order_acquire);
				uint64_t at = log.Tail.load(std::memory_order_relaxed);
				for (; at != head; at++) {
					const Record &record = log.Ring[at % RING_RECORDS];
					if (record.Site >= sums.size()) continue;
					Sum &sum = sums[record.Site];
					sum.Timed++;
					sum.EstimatedNanoseconds += static_cast<double>(record.Nanoseconds) * record.Every;
					sum.LongestNanoseconds = std::max<uint64_t>(sum.LongestNanoseconds, record.Nanoseconds);
				}
				log.Tail.store(head, std::memory_order_release);
				for (size_t site = 0; site < sums.size(); site++) {
					const uint64_t count = log.Counts[site].load(std::memory_order_relaxed);
					sums[site].Count += count - last.Counts[site];
					last.Counts[site] = count;
				}
				const uint64_t dropped = log.Dropped.load(std::memory_order_relaxed);
				Dropped += dropped - last.Dropped;
				last.Dropped = dropped;
			}
			return sums;
		}

	  private:
		struct Last {
			std::array<uint64_t, MAXIMUM_SITES> Counts{};
			uint64_t Dropped = 0;
		};
		std::vector<Last> Seen;
	};

	// Sites timed too often are sampled more thinly, quiet ones more fully.
	inline void Adapt(const std::vector<Sum> &sums, double seconds) {
		for (size_t index = 0; index < sums.size(); index++) {
			Site *site = Site::All()[index].load(std::memory_order_acquire);
			if (!site || site->Fixed) continue;
			const double rate = static_cast<double>(sums[index].Timed) / seconds;
			const uint16_t every = site->Every.load(std::memory_order_relaxed);
			if (rate > TIMED_PER_SECOND && every < 4096)
				site->Every.store(static_cast<uint16_t>(every * 2), std::memory_order_relaxed);
			else if (rate < TIMED_PER_SECOND * 0.35 && every > 1)
				site->Every.store(static_cast<uint16_t>(every / 2), std::memory_order_relaxed);
		}
	}

	// Switches capture on and writes one JSON line for each interval, from a
	// thread of low priority. Ends with a last line and switches capture off.
	//
	// `cost_ms` is the collector's own work. `dropped` over 0 means times are low;
	// counts stay exact.
	class Collector {
	  public:
		explicit Collector(const std::string &path, std::chrono::milliseconds interval = std::chrono::milliseconds(100))
			: File(std::fopen(path.c_str(), "w")) {
			// What an earlier capture left behind is not part of this one.
			Read.Drain();
			Read.Dropped = 0;
			for (std::atomic<Site *> &site : Site::All())
				if (Site *known = site.load(std::memory_order_acquire)) known->Every.store(1, std::memory_order_relaxed);
			Enabled.store(true, std::memory_order_relaxed);
			Worker = std::thread([this, interval] { Run(interval); });
		}
		~Collector() {
			Enabled.store(false, std::memory_order_relaxed);
			{
				const std::lock_guard guard(Lock);
				Ending = true;
			}
			Wake.notify_one();
			Worker.join();
			if (File) std::fclose(File);
		}

	  private:
		void Run(std::chrono::milliseconds interval) {
#if defined(__linux__)
			setpriority(PRIO_PROCESS, static_cast<id_t>(syscall(SYS_gettid)), 10);
#endif
			uint64_t before = Now();
			const uint64_t began = before;
			for (bool last = false; !last;) {
				{
					std::unique_lock lock(Lock);
					last = Wake.wait_for(lock, interval, [this] { return Ending; });
				}
				const uint64_t now = Now();
				const std::vector<Sum> sums = Read.Drain();
				const double seconds = static_cast<double>(now - before) / 1e9;
				Adapt(sums, seconds);
				Write(sums, static_cast<double>(now - began) / 1e6, seconds * 1e3, now);
				before = now;
			}
		}

		void Write(const std::vector<Sum> &sums, double at, double window, uint64_t started) {
			if (!File) return;
			std::fprintf(File, R"({"t_ms":%.1f,"window_ms":%.1f,"dropped":%llu,"sites":{)", at, window,
						 static_cast<unsigned long long>(Read.Dropped));
			const char *comma = "";
			for (size_t index = 0; index < sums.size(); index++) {
				const Site *site = Site::All()[index].load(std::memory_order_acquire);
				if (!site || !sums[index].Count) continue;
				const Sum &sum = sums[index];
				std::fprintf(File, R"(%s"%s":{"n":%llu)", comma, site->Name, static_cast<unsigned long long>(sum.Count));
				if (sum.Timed)
					std::fprintf(File, R"(,"timed":%llu,"est_ms":%.4f,"max_ms":%.4f)",
								 static_cast<unsigned long long>(sum.Timed), sum.EstimatedNanoseconds / 1e6,
								 static_cast<double>(sum.LongestNanoseconds) / 1e6);
				std::fputs("}", File);
				comma = ",";
			}
			std::fprintf(File, "},\"cost_ms\":%.4f}\n", static_cast<double>(Now() - started) / 1e6);
			std::fflush(File);
		}

		std::FILE *File;
		Reader Read;
		std::mutex Lock;
		std::condition_variable Wake;
		bool Ending = false;
		std::thread Worker;
	};
}
