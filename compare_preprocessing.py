from datetime import datetime

import pandas as pd
import umap
from plotly import graph_objects as go
from plotly.subplots import make_subplots

block_labels = pd.read_csv('data/block_labels.csv', header=None).to_numpy().ravel().astype(int)

conditions = [
    ('Normalization only', 'data/spikes_normalized_only.csv'),
    ('Smoothing only', 'data/spikes_smoothed_only.csv'),
    ('Smoothing + normalization', 'data/spikes_smoothed_normalized.csv'),
]

block_colors = {
    1: '#1f77b4',  # blue
    2: '#ff7f0e',  # orange
    3: '#2ca02c',  # green
    4: '#d62728',  # red
}
point_colors = [block_colors[b] for b in block_labels]

fig = make_subplots(
    rows=1, cols=3,
    specs=[[{'type': 'scene'}] * 3],
    subplot_titles=[title for title, _ in conditions],
)

for i, (title, filename) in enumerate(conditions):
    spikes = pd.read_csv(filename, header=None).to_numpy().T  # (n_bins, n_units)
    embedding = umap.UMAP(
        n_neighbors=40,
        n_components=3,
        min_dist=0.1,
        n_jobs=-1,
        metric='correlation'
    ).fit_transform(spikes)

    fig.add_trace(
        go.Scatter3d(
            x=embedding[:, 0],
            y=embedding[:, 1],
            z=embedding[:, 2],
            mode='markers',
            marker=dict(size=2, color=point_colors),
            showlegend=False,
        ),
        row=1, col=i + 1,
    )

# Dummy point per block so Plotly auto-generates a shared legend
for block, color in block_colors.items():
    fig.add_trace(
        go.Scatter3d(
            x=[None], y=[None], z=[None],
            mode='markers',
            marker=dict(size=6, color=color),
            name=f"Block {block}",
        ),
        row=1, col=1,
    )

timestamp = datetime.now().strftime('%Y%m%d_%H%M%S')
fig.write_html(f'figures/umap_preprocessing_comparison_{timestamp}.html')
