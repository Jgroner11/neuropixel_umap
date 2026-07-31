# `metadata` field reference

Documents how `np_data_reduced` was built from the raw session data (spike times, behavior/Bpod data, and tracking Excel export) for the 8-port patch-foraging maze task.

## Provenance

- **CreatedOn** — timestamp this reduced dataset was generated (`2026-07-16 16:24:43`).
- **ExcelSourceFile** — path to the raw video-tracking export this was built from (`I:\video\2026_05_26_npc4 check.xlsx`).
- **ExcelSheet** — sheet within that file used as the source (`'Corrected'`).
- **ExcelColumnsRemoved** — columns dropped from the raw Excel export (`'Trial time'`, `'Recording time'`) before building the `excel` table, likely because they were redundant with `frame_time_in_trial`/global time fields.
- **ExcelLeadingColumns** — columns kept and placed first in the `excel` table (`'frame_time_in_trial'`, `'frame_idx_in_trial'`).
- **SourceNPVariable** — where unit spike times/identities came from in the original data (`np_data.spikeTimesandIdentities`), used to build the `SpikeTime`/`SpikeIdentity` columns in `trials`.
- **SourceUnitsVariable** — where unit metadata came from (`np_data.neuropixels_raw.units`), used to build the `units` table.

## Spike time alignment

- **AlignShiftSecRemovedFromSpikeTimes** — a fixed offset (seconds) subtracted from every raw spike time to align neural recording clock with behavioral trial clock.
- **SpikeTimeCorrection** — the formula applied: `SpikeTime = original spike time - AlignShiftSecRemovedFromSpikeTimes`.
- **NegativeSpikeRule** — after applying the shift, some spikes end up with negative (nonsensical) times relative to their assigned trial. Rule: reassign them backward to the preceding trial (as `preceding trial duration + negative spike time`), repeating further back if still negative; spikes that fall before the very first selected trial are discarded outright.
- **NumberOfInitiallyNegativeCorrectedSpikes** — how many spikes needed this correction (1,452,394).
- **NumberOfNegativeSpikesMovedToEarlierTrials** — how many were successfully reassigned to an earlier trial (1,448,281).
- **NumberOfNegativeSpikesDiscardedBeforeFirstSelectedTrial** — how many couldn't be reassigned and were dropped (4,113) because they preceded the first selected trial.
- **NumberOfNonFiniteSpikePairsRemoved** — spike time/identity pairs removed for being non-finite (NaN/Inf), i.e. corrupted entries (0 here — none needed removal).

## Trial timing definitions

These define how key per-trial timestamps in `trials` were computed from the raw Bpod (`SessionData`) state-machine log — relevant for relating neural/behavioral events to trial structure (e.g. port visit, reward delivery, patch depletion timing):

- **TrialDurationDefinition** — trial duration = `TrialEnd(1,1) - TimerTrig1(1,2)`, in behavioral trial time (i.e. time from the trial's start trigger to its end).
- **RewardTimeDefinition** — reward time = `RewardConsumption(1,1) - TimerTrig1(1,2)`, i.e. time from trial start until the animal consumed the reward — this is what populates `RewardTimeInTrial`.
- **GlobalTimeDefinition** — a session-wide clock: each selected trial's start time relative to the first selected trial's start time — this is what populates `TrialStartGlobalTime`, letting you align trials, spikes, and tracking data on one common timeline.
- **TrialTypesCorrection** — the `Port` column (which of the 8 ports was used) is read from `SessionData.TrialTypes(2:end)` — i.e. shifted by one index relative to the raw Bpod log, presumably to correct an off-by-one between trial-type logging and actual trial execution.

## Trial selection

- **NPTrialsSelected** / **BehaviorTrialsSelected** — 458×1 index vectors mapping which Neuropixels-recorded trials correspond to which behavioral (Bpod) trials; only trials present in both were kept.
- **NumberOfSelectedTrials** — total trials retained after filtering (458), matching the row count of `trials`.
- **NumberOfTrialsWithoutFiniteRewardTime** — trials excluded/flagged for not having a valid (finite) reward time, e.g. omission trials or logging errors (0 here).
- **NumberOfTrialsWithSpikeIdentityLengthMismatch** — trials where `SpikeTime` and `SpikeIdentity` vectors didn't match in length (a data-integrity check) — none found (0).
- **SelectedTrialDurations** — 458×1 vector of each selected trial's duration (seconds), computed per `TrialDurationDefinition`.
