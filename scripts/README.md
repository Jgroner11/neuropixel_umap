# Maintenance scripts

Housekeeping for the generated figures in `figures/`. Both are PowerShell and
locate the repo relative to their own location, so they can be run from any
working directory.

## Figure layout

`make_umap_plot.py` writes every plot to `figures/working/`, with a timestamp in
the filename. That directory is the current batch: whatever you have generated
but not yet sorted through. The two scripts below empty it, in the two ways you
would normally want to.

- `figures/working/` — fresh output, regenerated freely
- `figures/past/` — figures kept from earlier rounds

All of `figures/` is gitignored, so nothing here is tracked by git.

## `clear_working_figures.ps1`

Deletes every file in `figures/working/`. Use it when a batch of plots was
exploratory and none are worth keeping.

```powershell
pwsh scripts/clear_working_figures.ps1
```

Deletion is permanent — files do not go to the Recycle Bin. Each deleted name is
printed. If the directory is missing or empty, the script reports that and exits
without error.

## `archive_working_figures.ps1`

Moves every file in `figures/working/` to `figures/past/`, creating `past/` if it
does not exist yet. Use it when the current batch is worth keeping and you want
a clean slate for the next run.

```powershell
pwsh scripts/archive_working_figures.ps1
```

If a file of the same name already exists in `figures/past/`, that file is left
alone and the one in `working/` is skipped rather than overwritten — figure names
are timestamped, so a collision means the same figure is already archived. The
script prints a moved/skipped count at the end; anything skipped stays in
`working/` for you to deal with.
