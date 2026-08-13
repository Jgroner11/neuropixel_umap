import hashlib
from datetime import datetime
from pathlib import Path

import numpy as np
import pandas as pd
import umap
from plotly import graph_objects as go

# Categorical: 'port', 'patch', 'outcome'
# Continuous:  'time_to_reward', 'time_in_session', 'time_in_block'
coloring = 'port'

# Everything that changes the embedding itself. n_jobs is deliberately not here:
# it affects speed, not the result, so it must not be part of the cache key.
umap_params = dict(
    n_neighbors=40,
    n_components=3,
    min_dist=0.1,
    metric='correlation',
)

# Must match session_path in extract_umap_data.m, which suffixes its exports
# with this so one session's spikes cannot be paired with another's labels.
session = 'reduced_np_data_17_05_2026'

spikes_path = Path(f'data/binned_spikes_{session}.csv')
labels_path = Path(f'data/labels_{session}.csv')
cache_dir = Path('data/umap_cache')

# Categorical colorings: one explicit color per label value, shown as a legend.
categorical_colors = {
    'patch': {
        1: '#CC4054',
        2: '#3373CC',
        3: '#409959',
        4: '#8C66B3',
    },
    'port': {
        0: 'gray',
        1: '#CC4054',
        2: '#FF8C80',
        3: '#3373CC',
        4: '#8CBFFF',
        5: '#409959',
        6: '#A6CC8C',
        7: '#8C66B3',
        8: '#E699D9',
    },
    'outcome': {
        0: 'gray',
        1: 'green',
        2: 'red',
    },
}

categorical_names = {
    'patch': {p: f"Patch {p}" for p in categorical_colors['patch']},
    'port': {p: ("No port" if p == 0 else f"Port {p}") for p in categorical_colors['port']},
    'outcome': {
        0: 'Other trials',
        1: 'Final block, correct patch',
        2: 'Final block, wrong patch',
    },
}

# Continuous colorings: a colorscale, shown as a colorbar. Session and block
# time are magnitudes, so they get a sequential scale. Time to reward has a
# meaningful zero with opposite signs either side, so it gets a diverging
# scale pinned so the neutral midpoint lands exactly on the reward.
continuous_scales = {
    'time_to_reward': dict(colorscale='RdBu', title='Seconds from reward', cmid=0),
    'time_in_session': dict(colorscale='Viridis', title='Seconds into session'),
    'time_in_block': dict(colorscale='Viridis', title='Seconds into block'),
}

is_categorical = coloring in categorical_colors

# One row per bin, one column per coloring
labels = pd.read_csv(labels_path)[coloring].to_numpy()

if is_categorical:
    label_colors = categorical_colors[coloring]
    label_names = categorical_names[coloring]
    marker = dict(size=2, color=[label_colors[label] for label in labels.astype(int)])
else:
    scale = continuous_scales[coloring]
    marker = dict(
        size=2,
        color=labels,
        colorscale=scale['colorscale'],
        cmid=scale.get('cmid'),
        colorbar=dict(title=scale['title']),
    )

# The embedding does not depend on `coloring`, so switching colorings reuses a
# cached run instead of re-parsing the spikes and re-fitting UMAP.

# Hash the spike matrix so re-running the MATLAB script (different bin size,
# sigma, unit filtering, ...) produces a different cache file rather than
# silently reusing an embedding of the previous spikes. Read in chunks: the
# file is a few hundred MB.
spikes_hash = hashlib.sha256()
with open(spikes_path, 'rb') as f:
    for chunk in iter(lambda: f.read(1024 * 1024), b''):
        spikes_hash.update(chunk)

param_slug = (
    f"nn{umap_params['n_neighbors']}"
    f"_nc{umap_params['n_components']}"
    f"_md{umap_params['min_dist']}"
    f"_{umap_params['metric']}"
)
cache_path = cache_dir / f'{param_slug}_{spikes_hash.hexdigest()[:8]}.npy'

if cache_path.exists():
    print(f'Loading cached embedding: {cache_path}')
    embedding = np.load(cache_path)
else:
    print(f'No cached embedding, running UMAP: {cache_path}')
    spikes = pd.read_csv(spikes_path, header=None).to_numpy().T  # (n_bins, n_units)
    embedding = umap.UMAP(**umap_params, n_jobs=-1).fit_transform(spikes)

    cache_dir.mkdir(parents=True, exist_ok=True)
    np.save(cache_path, embedding)

# Catches a cache file paired with labels from a different MATLAB run
assert len(embedding) == len(labels), (
    f'{len(embedding)} embedded bins but {len(labels)} labels'
)

fig = go.Figure(go.Scatter3d(
    x=embedding[:, 0],
    y=embedding[:, 1],
    z=embedding[:, 2],
    mode='markers',
    marker=marker,
    showlegend=False,
))

# Dummy point per label so Plotly auto-generates a legend. Continuous
# colorings identify themselves through the colorbar instead.
if is_categorical:
    for label, color in label_colors.items():
        fig.add_trace(go.Scatter3d(
            x=[None], y=[None], z=[None],
            mode='markers',
            marker=dict(size=6, color=color),
            name=label_names[label],
        ))

fig.update_layout(title=coloring)

# Current batch of plots; see scripts/README.md for clearing/archiving it
output_dir = Path('figures/working')
output_dir.mkdir(parents=True, exist_ok=True)

timestamp = datetime.now().strftime('%Y%m%d_%H%M%S')
fig.write_html(output_dir / f'umap_{session}_{coloring}_{timestamp}.html')

