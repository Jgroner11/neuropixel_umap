from datetime import datetime
from pathlib import Path

import matplotlib.pyplot as plt

png_path = 'data/maze.png'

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

# The positions come from the video tracking export, so they share this frame,
# but they are in cm (excel.Properties.VariableUnits) rather than pixels: the
# origin sits inside the maze, hence the negative values, and y increases
# upward, opposite to pixel rows. Converting therefore needs a uniform scale
# plus an origin, and the y flip is handled by imshow drawing row 0 at the top
# of the extent.
#
# These three numbers are estimated by eye from data/maze_port_locations.png,
# the same frame with all 8 ports labelled, so expect to nudge them. Deriving
# the extent from a single scale keeps the maze from being stretched no matter
# how they are tuned.
origin_x, origin_y = -143.0, 98.0  # cm coordinates of the top-left pixel
cm_per_pixel = 0.225

img = plt.imread(png_path)
height, width = img.shape[:2]

print(f'{png_path}: {width} x {height} (width x height, pixels)')

extent = (
    origin_x,
    origin_x + width * cm_per_pixel,
    origin_y - height * cm_per_pixel,
    origin_y,
)
print('extent (left, right, bottom, top): ' + ', '.join(f'{v:.1f}' for v in extent))

fig, ax = plt.subplots()
ax.imshow(img, extent=extent)

x = [pos[0] for pos in port_positions.values()]
y = [pos[1] for pos in port_positions.values()]
ax.scatter(x, y, s=40, color='red', zorder=2)

for port, (port_x, port_y) in port_positions.items():
    ax.annotate(
        f'Port {port}',
        (port_x, port_y),
        textcoords='offset points',
        xytext=(0, 7),
        ha='center',
        color='red',
        fontsize=8,
    )

ax.set_aspect('equal')  # so the maze isn't distorted
ax.set_xlabel('X (cm)')
ax.set_ylabel('Y (cm)')

# Current batch of plots; see scripts/README.md for clearing/archiving it
output_dir = Path('figures/working')
output_dir.mkdir(parents=True, exist_ok=True)

timestamp = datetime.now().strftime('%Y%m%d_%H%M%S')
fig.savefig(output_dir / f'maze_port_positions_{timestamp}.png', dpi=200, bbox_inches='tight')
