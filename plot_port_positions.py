from plotly import graph_objects as go

# Same estimated positions as port_positions in extract_umap_data.m
port_positions = {
    1: (39.9, 88.4),
    2: (-14.2, 88.3),
    3: (-136, 82.7),
    4: (-87, 85.8),
    5: (-134, -60.5),
    6: (-85.8, -63.1),
    7: (41, -61.3),
    8: (-13.3, -63.1),
}

x = [pos[0] for pos in port_positions.values()]
y = [pos[1] for pos in port_positions.values()]
labels = [f"Port {port}" for port in port_positions]

fig = go.Figure(go.Scatter(
    x=x,
    y=y,
    mode='markers+text',
    text=labels,
    textposition='top center',
    marker=dict(size=14),
))

fig.update_layout(
    title='Estimated port positions',
    xaxis_title='X',
    yaxis_title='Y',
    yaxis=dict(scaleanchor='x', scaleratio=1),  # equal aspect ratio, so the shape isn't distorted
)

fig.write_html('figures/port_positions.html')
