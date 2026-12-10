--!strict
-- Bench: compares implementations of the same job. runs cases alternately (so noise hits all of them),
-- after a warmup, and reports the median and best time per call. runs in Studio and in lune.
-- keep one sample short (under ~50 ms) so Studio does not flag the script as hanging.
--
--   local Bench = require(path.to.Bench)
--   Bench.Report(Bench.Run({
--       { Name = "concat", Fn = function() return a .. b .. c end },
--       { Name = "interp", Fn = function() return `{a}{b}{c}` end },
--   }))

export type Case = { Name: string, Fn: () -> any }
export type Options = { Samples: number?, Iterations: number?, Warmup: number? }
export type Result = { Name: string, MedianNs: number, BestNs: number }

local Bench = {}

-- written to so results stay used
local _sink: any = nil

local function sample(fn: () -> any, iterations: number): number
	local start = os.clock()
	for _ = 1, iterations do
		_sink = fn()
	end
	return (os.clock() - start) / iterations * 1e9
end

function Bench.Run(cases: { Case }, options: Options?): { Result }
	local samples = options and options.Samples or 31
	local iterations = options and options.Iterations or 10_000
	local warmup = options and options.Warmup or 3

	local times: { { number } } = {}
	for index, case in cases do
		times[index] = table.create(samples)
		for _ = 1, warmup do
			sample(case.Fn, iterations)
		end
	end

	for _ = 1, samples do
		for index, case in cases do
			table.insert(times[index], sample(case.Fn, iterations))
		end
	end

	local results: { Result } = {}
	for index, case in cases do
		local sorted = times[index]
		table.sort(sorted)
		table.insert(results, {
			Name = case.Name,
			MedianNs = sorted[(#sorted + 1) // 2],
			BestNs = sorted[1],
		})
	end
	_sink = nil
	return results
end

-- prints one line per case, relative to the first case
function Bench.Report(results: { Result })
	local base = results[1] and results[1].MedianNs or 1
	for _, result in results do
		print(string.format(
			"[bench] %-24s median %9.1f ns  best %9.1f ns  x%.2f",
			result.Name,
			result.MedianNs,
			result.BestNs,
			result.MedianNs / base
		))
	end
end

return Bench
