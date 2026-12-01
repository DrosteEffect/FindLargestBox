# `findLargestBox2D` & `findLargestBox3D` & `findLargestBoxND` #

Three MATLAB functions for finding the largest axis-aligned rectangle (2D), rectangular cuboid (3D), or hyperrectangle (any number of dimensions) within boolean occupancy grids.

## Overview ##

These MATLAB functions solve the classic computational geometry problem of finding the largest axis-aligned boxes within a boolean mask. The 2D version finds the maximum-area rectangles, the 3D version finds the maximum-volume cuboids, and the ND version generalizes both to the maximum-hypervolume hyperrectangles of an N-dimensional mask. All three use efficient algorithms with polynomial time complexity and are designed to be memory-conscious, supporting multiple input formats including logical matrices/arrays, numeric matrices/arrays, sparse matrices (2D only), and coordinate index vectors.

The [largest empty rectangle](https://en.wikipedia.org/wiki/Largest_empty_rectangle) problem has applications in VLSI design, computer graphics, image processing, robotics, architecture, data visualization, and manufacturing. The naive approach of checking every possible rectangle has exponential complexity, but these functions implement well-known efficient algorithms that find the globally optimal solution in polynomial time.

The ND function handles 2D and 3D masks too, and generally returns the same boxes as the 2D and 3D functions (but perhaps in a different order). Use `findLargestBox2D` or `findLargestBox3D` when you only need those cases (they offer sparse input in 2D, and dedicated option names), and use `findLargestBoxND` for four or more dimensions or when you need per-dimension size limits in a single call.

---

## Algorithms ##

### 2D: Histogram-Based Method ###

The `findLargestBox2D` function uses a histogram-based algorithm that treats each row as the base of a histogram. For each row, the algorithm maintains a height array where each element represents the number of consecutive usable elements above that position in its column. When a blocked element is encountered, the height resets to zero. The algorithm then uses a stack-based method to find the largest rectangle that fits under each histogram in linear time. The key insight is that every rectangle has some row serving as its bottom edge, so by checking all possible bottom edges efficiently, we can find the global optimum.

### 3D: Slab-Collapse Method ###

The `findLargestBox3D` function extends the 2D algorithm using an exact slab-collapse approach. The algorithm first identifies the smallest dimension to use for iteration, which minimises the O(N²) cost of checking all thickness ranges. For each pair of slabs defining a thickness, the algorithm computes a 2D slab by taking the logical AND of all slabs in that range, then calls `findLargestBox2D` on this slab to find the maximum area. The volume is calculated as area times thickness. An early exit optimisation stops iteration when a slab contains no usable elements, since no thicker box is possible from that starting slab. Finally, the result is mapped back to the original coordinate system.

### ND: Recursive Slab-Collapse Method ###

The `findLargestBoxND` function generalizes the 3D approach to any number of dimensions using a recursive slab-collapse.

The same early exits apply as in 3D: iteration over a range stops as soon as the slab becomes empty. For index-vector input the coordinates stay coordinate-based (using set intersection) until the final 2D matrix is built, so a full N-dimensional mask is never created.

---

## What These Functions Can Do ##

These functions find one or more rectangles, cuboids or hyperrectangles of the same maximum size. All three accept flexible input formats including logical or numeric matrices and arrays, sparse matrices (2D only, since MATLAB does not support native 3D sparse arrays), and index vectors specifying coordinates. An optional `maxN` parameter controls how many equal-area rectangles, equal-volume cuboids, or equal-hypervolume hyperrectangles are returned.

The algorithms find exact, globally optimal solutions. They do not use heuristics or approximations, so the returned box is guaranteed to have the maximum possible area, volume or hypervolume among all axis-aligned candidates. All three functions also accept optional size constraints (minimum/maximum area, volume or hypervolume, and per-dimension sizes) to restrict results to a desired range.

## What These Functions Cannot Do ##

The algorithms work exclusively with axis-aligned shapes. They cannot find rotated rectangles or boxes, even when a rotated shape would have a larger area or volume — for example, a diagonal corridor at 45 degrees might allow a large rotated rectangle, but these functions will only find the largest axis-aligned one. Finding rotated shapes requires completely different algorithms such as rotating calipers or convex hull methods.

The functions operate on binary masks where elements are either usable or blocked. They cannot handle weighted grids or grayscale images where different elements have different costs or values. All usable elements are treated equally, so optimisation based on element values or minimising cost is not supported.

---

## Syntax ##

### `findLargestBox2D` ###

	bIdx = findLargestBox2D(mask)
	bIdx = findLargestBox2D(pixR, pixC)
	bIdx = findLargestBox2D(..., <name-value options>)
	[bIdx, bSize, area, info, uniA] = findLargestBox2D(...)

### `findLargestBox3D` ###

	bIdx = findLargestBox3D(mask)
	bIdx = findLargestBox3D(voxR, voxC, voxP)
	bIdx = findLargestBox3D(..., <name-value options>)
	[bIdx, bSize, volume, info, uniV] = findLargestBox3D(...)

### `findLargestBoxND` ###

	bIdx = findLargestBoxND(mask)
	bIdx = findLargestBoxND(idx1, ..., idxN)
	bIdx = findLargestBoxND(..., <name-value options>)
	[bIdx, bSize, hyperVol, info, uniHV] = findLargestBoxND(...)

---

## Options ##

All functions accept options supplied either as a scalar structure or as comma-separated name-value pairs. Field names and string values are case-insensitive.

### `findLargestBox2D` and `findLargestBox3D` ###

| Field Name  | Default    | Description |
|-------------|------------|-------------|
| `display`   | `'silent'` | Feedback level: `'silent'`, `'summary'`, `'verbose'`, or `'waitbar'` |
| `maxN`      | `Inf`      | Maximum number of equal-area rectangles/equal-volume cuboids to return |
| `minArea`   | `1`        | Minimum rectangle area in pixels (2D only) |
| `maxArea`   | `Inf`      | Maximum rectangle area in pixels (2D only) |
| `minVolume` | `1`        | Minimum cuboid volume in voxels (3D only) |
| `maxVolume` | `Inf`      | Maximum cuboid volume in voxels (3D only) |
| `minHeight` | `1`        | Minimum height in rows |
| `maxHeight` | `Inf`      | Maximum height in rows |
| `minWidth`  | `1`        | Minimum width in columns |
| `maxWidth`  | `Inf`      | Maximum width in columns |
| `minDepth`  | `1`        | Minimum depth in pages (3D only) |
| `maxDepth`  | `Inf`      | Maximum depth in pages (3D only) |

### `findLargestBoxND` ###

| Field Name | Default    | Description |
|------------|------------|-------------|
| `display`  | `'silent'` | Feedback level: `'silent'`, `'summary'`, `'verbose'`, or `'waitbar'` |
| `maxN`     | `Inf`      | Maximum number of equal-hypervolume hyperrectangles to return |
| `minHV`    | `1`        | Minimum hypervolume in elements |
| `maxHV`    | `Inf`      | Maximum hypervolume in elements |
| `minSize`  | `1`        | Minimum box size: a whole-number scalar (applies to every dimension) or a vector (one value per dimension) |
| `maxSize`  | `Inf`      | Maximum box size: a whole-number scalar (applies to every dimension) or a vector (one value per dimension) |

Vectors given for `minSize` and `maxSize` are padded with trailing neutral values (`1` for `minSize`, `Inf` for `maxSize`). If a vector is longer than the number of dimensions of the mask then the trailing dimensions of the mask have size one. Per-dimension sizes refer to the dimensions of the input, so for a 3D mask `'maxSize',[3,Inf,2]` limits the height to 3 rows and the depth to 2 pages.

---

## Examples ##

From `findLargestBox2D.m`:

	>> mask = sparse(10000, 10000);
	>> mask(1000:1010, 2000:2050) = 1; % 11x51
	>> [bIdx, bSize, area] = findLargestBox2D(mask)
	bIdx = [1000,1010, 2000,2050]
	bSize = [11, 51]
	area = 561

	>> mask = false(9,9);
	>> mask(2:5, 2:3) = true; % 4x2
	>> mask(5:7, 3:8) = true; % 3x6
	>> [bIdx, bSize, area] = findLargestBox2D(mask)
	bIdx = [5,7, 3,8]
	bSize = [3, 6]
	area = 18

	>> [rows, cols] = find(mask);
	>> [bIdx, bSize, area] = findLargestBox2D(rows, cols)
	bIdx = [5,7, 3,8]
	bSize = [3, 6]
	area = 18

	>> [~, ~, ~, info] = findLargestBox2D(mask);
	>> info.box.height    = 3
	>> info.box.width     = 6
	>> info.box.area      = 18

From `findLargestBox3D.m`:

	>> mask = false(9,9,9);
	>> mask(2:3, 2:5, 2:4) = true; % 2x4x3
	>> mask(3:5, 3:7, 3:6) = true; % 3x5x4
	>> [bIdx, bSize, volume] = findLargestBox3D(mask)
	bIdx = [3,5, 3,7, 3,6]
	bSize = [3, 5, 4]
	volume = 60

	>> [voxR, voxC, voxP] = ind2sub(size(mask), find(mask));
	>> [bIdx, bSize, volume] = findLargestBox3D(voxR, voxC, voxP)
	bIdx = [3,5, 3,7, 3,6]
	bSize = [3, 5, 4]
	volume = 60

	>> [~, ~, ~, info] = findLargestBox3D(mask);
	>> info.box.height    = 3
	>> info.box.width     = 5
	>> info.box.depth     = 4
	>> info.box.volume    = 60

From `findLargestBoxND.m`:

	>> mask = false(9,9,9);
	>> mask(2:3, 2:5, 2:4) = true; % 2x4x3
	>> mask(3:5, 3:7, 3:6) = true; % 3x5x4
	>> [bIdx, bSize, hVol] = findLargestBoxND(mask)
	bIdx = [3,5, 3,7, 3,6]
	bSize = [3, 5, 4]
	hVol = 60

	>> [idxR, idxC, idxP] = ind2sub(size(mask), find(mask));
	>> [bIdx, bSize, hVol] = findLargestBoxND(idxR, idxC, idxP)
	bIdx = [3,5, 3,7, 3,6]
	bSize = [3, 5, 4]
	hVol = 60

	>> mask = false(9,9);
	>> mask(2:5, 2:3) = true; % 4x2
	>> mask(5:7, 3:8) = true; % 3x6
	>> [bIdx, bSize, hVol] = findLargestBoxND(mask)
	bIdx = [5,7, 3,8]
	bSize = [3, 6]
	hVol = 18

	>> mask = false(5,5,5,5);
	>> mask(2:4, 2:3, 2:5, 1:3) = true; % 3x2x4x3
	>> [bIdx, bSize, hVol] = findLargestBoxND(mask)
	bIdx = [2,4, 2,3, 2,5, 1,3]
	bSize = [3, 2, 4, 3]
	hVol = 72

Limiting the box size in individual dimensions (ND):

	>> mask = true(4,5,3);
	>> [bIdx, bSize, hVol] = findLargestBoxND(mask, 'maxSize',[Inf,3], 'maxN',1)
	bIdx = [1,4, 1,3, 1,3]
	bSize = [4, 3, 3]
	hVol = 36

---

## Output Arguments ##

### `findLargestBox2D` ###

| Output  | Size   | Description |
|---------|--------|-------------|
| `bIdx`  | *N×4*  | `[r1, r2, c1, c2]` — the first and last row and column indices of each rectangle. Empty (`[]`) if none found. |
| `bSize` | *N×2*  | `[height, width]` — the extent of each rectangle in pixels. Empty (`[]`) if none found. |
| `area`  | scalar | Area of the largest rectangle(s), in pixels. Zero (`0`) if none found. |
| `info`  | scalar | Struct of geometry and diagnostic information (see below). |
| `uniA`  | scalar | Area of the union of all found rectangles, taking overlaps into account. |

The `info` structure contains the following fields:

- `.options`       — the option set used
- `.inputFormat`   — `'matrix'`, `'sparse'`, or `'indices'`
- `.rowsProcessed` — number of mask rows processed
- `.numBoxes`      — number of rectangles found
- `.timeTotal`     — total execution time in seconds

If any rectangles are found, then `info` also contains the the `box` field, an *Nx1* nested struct with geometric information about each rectangle.

### `findLargestBox3D` ###

| Output    | Size   | Description |
|-----------|--------|-------------|
| `bIdx`    | *N×6*  | `[r1, r2, c1, c2, p1, p2]` — the first and last row, column, and page indices of each cuboid. Empty (`[]`) if none found. |
| `bSize`   | *N×3*  | `[height, width, depth]` — the extent of each cuboid in voxels. Empty (`[]`) if none found. |
| `volume`  | scalar | Volume of the largest cuboid(s), in voxels. Zero (`0`) if none found. |
| `info`    | scalar | Struct of geometry and diagnostic information (see below). |
| `uniV`    | scalar | Volume of the union of all found cuboids, taking overlaps into account.

The `info` structure contains the following fields:

- `.options`        — the option set used
- `.inputFormat`    — `'array'` or `'indices'`
- `.slabDimension`  — dimension used for slab iteration (1, 2, or 3)
- `.slabsProcessed` — total slab pairs processed
- `.numBoxes`       — number of cuboids found
- `.time2DFun`      — cumulative time spent in `findLargestBox2D`, in seconds
- `.timeTotal`      — total execution time in seconds

If any cuboids are found, then `info` also contains the `box` field, an *Nx1* nested struct with geometric information about each cuboid.

### `findLargestBoxND` ###

Here *D* is the number of dimensions (the larger of `ndims(mask)` and the lengths of any `minSize` / `maxSize` vectors, or the number of index vectors).

| Output     | Size    | Description |
|------------|---------|-------------|
| `bIdx`     | *N×2D*  | `[x11, x12, ..., xD1, xD2]` — the first and last index in each dimension, of each hyperrectangle. Empty (`[]`) if none found. |
| `bSize`    | *N×D*   | `[s1, ..., sD]` — the extent of each hyperrectangle in each dimension. Empty (`[]`) if none found. |
| `hyperVol` | scalar  | Hypervolume of the largest hyperrectangle(s), in elements. Zero (`0`) if none found. |
| `info`     | scalar  | Struct of geometry and diagnostic information (see below). |
| `uniHV`    | scalar  | Hypervolume of the union of all found hyperrectangles, taking overlaps into account. |

The `info` structure contains the following fields:

- `.options`         — the option set used
- `.inputFormat`     — `'array'` or `'indices'`
- `.numDimensions`   — number of dimensions
- `.rangesProcessed` — number of coordinate ranges processed
- `.numBoxes`        — number of hyperrectangles found
- `.timeTotal`       — total execution time in seconds

If any hyperrectangles are found, then `info` also contains the `box` field, an *Nx1* nested struct with geometric information about each hyperrectangle.

### Order of equal-size results ###

When several boxes share the maximum size they are returned in the order that they are found. The ND function reorders the dimensions by size (smallest first) before searching, so for masks that have more rows than columns, or more generally whose dimension sizes are not already in ascending order, the order of tied boxes follows the reordered dimensions. The set of boxes is not affected, and the order is the same for array and index input of the same mask.

## Performance Characteristics ##

The basic 2D histogram search has O(rows × cols) time complexity, which is optimal since every element must be examined, and O(cols) working memory. In practice, performance varies with data patterns, as masks with many consecutive usable elements benefit from better cache performance and fewer stack operations. Size and area constraints may add candidate-evaluation work. When the mask and constraints produce multiple equal-area rectangles, enumerating and storing them adds result-dependent time and memory, subject to the `maxN` limit. Duplicate suppression can add further processing.

The core 3D search has O(M × N²) time complexity, where N is the minimum dimension and M is the product of the other two. The automatic selection of the smallest dimension for iteration can noticeably impact performance. For a 100×200×50 mask, iterating along the smallest dimension (50) requires about 50 million operations, whereas iterating along the largest dimension (200) would require about 200 million operations (a 4-fold difference). Size and volume constraints may add candidate-evaluation work. When the mask and constraints produce multiple equal-volume cuboids, enumerating and storing them adds result-dependent time and memory, subject to the `maxN` limit.

The core ND search has O(M × S²) time complexity, where M is the product of the two largest dimension sizes and S is the product of all the other dimension sizes. Sorting the dimensions in ascending order puts the largest sizes in the cheap terminal 2D step and the smallest sizes in the expensive slab ranges, which minimises S. For three dimensions this is the same cost as `findLargestBox3D`, but each extra dimension multiplies the number of slab ranges, so masks with many dimensions should have small sizes in all but the two largest dimensions. Size and hypervolume constraints may add candidate-evaluation work. When the mask and constraints produce multiple equal-hypervolume hyperrectangles, enumerating and storing them adds result-dependent time and memory, subject to the `maxN` limit.

Memory usage is carefully optimised in all three functions. For sparse or index input, the 2D function materialises only one pixel row at a time, but runtime and indexing storage still depend on the occupied row and column spans and maximum index values. The 3D function stores one 2D slab whose size is determined by the two largest dimensions when using array input, or performs coordinate set operations without creating a full 3D mask when using index input. Coordinate intersection can greatly reduce memory use when the coordinate distribution is suitable, but runtime still depends on coordinate span as well as the number and arrangement of usable voxels. The ND function permutes the array once (a copy is made only if the dimensions are reordered) and then holds one slab per recursion level, while index input performs coordinate set operations until the final 2D matrix is created. Index input avoids a full N-D mask until the terminal 2D stage, but range iteration and terminal 2D matrix sizes still depend on occupied coordinate spans.
