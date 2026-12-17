// g++ -std=c++20 -O2 -pthread probe_test.cpp -o probe_test && ./probe_test
// Add -fsanitize=thread for the race check. Prints the cost on this machine.

#include "probe.hpp"

#include <cstdlib>
#include <fstream>

static void Check(bool holds, const char *what) {
	std::printf("%s %s\n", holds ? "ok  " : "FAIL", what);
	if (!holds) std::exit(1);
}

static void Spin(uint64_t nanoseconds) {
	for (const uint64_t end = probe::Now() + nanoseconds; probe::Now() < end;) {}
}

static probe::Site ITEMS("items");
static probe::Site WORK("work");
static probe::Site FLOOD("flood", true);
static probe::Site COST("cost");

int main() {
	probe::Reader reader;

	{ probe::Span ignored(WORK); }
	probe::Count(ITEMS, 5);
	Check(reader.Drain()[ITEMS.Index].Count == 0, "off records nothing");

	probe::Enabled = true;
	std::vector<std::thread> threads;
	for (int thread = 0; thread < 8; thread++)
		threads.emplace_back([] {
			for (int i = 0; i < 100'000; i++)
				probe::Count(ITEMS, 2);
		});
	uint64_t items = 0;
	for (int i = 0; i < 50; i++)
		items += reader.Drain()[ITEMS.Index].Count;
	for (std::thread &thread : threads)
		thread.join();
	items += reader.Drain()[ITEMS.Index].Count;
	Check(items == 1'600'000, "counts of 8 threads are exact while they are drained");

	WORK.Every = 8;
	uint64_t real = 0;
	for (int i = 0; i < 20'000; i++) {
		const uint64_t start = probe::Now();
		{
			probe::Span span(WORK);
			Spin(i % 8 ? 1'000 : 9'000); // a rhythm a fixed step would fall in with
		}
		real += probe::Now() - start;
	}
	const probe::Sum work = reader.Drain()[WORK.Index];
	const double ratio = work.EstimatedNanoseconds / static_cast<double>(real);
	std::printf("     estimate / real = %.3f from %llu of 20000\n", ratio, static_cast<unsigned long long>(work.Timed));
	Check(work.Count == 20'000 && work.Timed < 4'000, "sampled spans are counted exactly and timed 1 in 8");
	Check(ratio > 0.75 && ratio < 1.25, "the estimate is close to the real sum");

	for (size_t i = 0; i < probe::RING_RECORDS + 100; i++)
		probe::Span span(FLOOD);
	const probe::Sum flood = reader.Drain()[FLOOD.Index];
	Check(flood.Count == probe::RING_RECORDS + 100 && flood.Timed == probe::RING_RECORDS && reader.Dropped == 100,
		  "a full ring drops, counts the drops and never waits");

	const auto cost = [](auto &&body) {
		constexpr int TIMES = 1'000'000;
		const uint64_t start = probe::Now();
		for (int i = 0; i < TIMES; i++) {
			body();
			std::atomic_signal_fence(std::memory_order_seq_cst);
		}
		return static_cast<double>(probe::Now() - start) / TIMES;
	};
	COST.Every = 16;
	const double count = cost([] { probe::Count(COST); });
	const double sampled = cost([] { probe::Span span(COST); });
	COST.Every = 1;
	const double timed = cost([] { probe::Span span(COST); });
	probe::Enabled = false;
	const double off = cost([] { probe::Span span(COST); });
	std::printf("     ns a call: off %.2f, count %.2f, span 1 in 16 %.1f, span timed %.1f\n", off, count, sampled, timed);
	reader.Drain();

	const std::string path = "probe_test.jsonl";
	{
		probe::Collector collector(path, std::chrono::milliseconds(10));
		for (int i = 0; i < 5; i++) {
			probe::Span span(WORK);
			Spin(5'000'000);
		}
	}
	std::ifstream file(path);
	std::string line, text;
	while (std::getline(file, line))
		text += line + "\n";
	std::remove(path.c_str());
	std::printf("     %s", text.substr(0, text.find('\n') + 1).c_str());
	Check(text.find("\"work\"") != std::string::npos && text.find("\"max_ms\":5.") != std::string::npos,
		  "the collector finds a planted 5 ms sleep");
	Check(!probe::Enabled, "ending the collector switches capture off");
}
