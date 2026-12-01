%% |FINDLARGESTBOX2D| User Guide
%
% The function
% |findLargestBox2D| finds the maximum-area axis-aligned rectangle(s)
% within a 2D boolean mask using a histogram search whose basic unconstrained
% cost is <https://en.wikipedia.org/wiki/Big_O_notation O(rows*cols)> .
%
% The function accepts the mask as a logical matrix, a numeric matrix, a
% sparse matrix, or as row- and column-index vectors. Optional name-value
% arguments allow the user to specify the maximum number of matches, as
% well as limits on the rectangle width(s), height(s) and area(s).
%
% For 3D masks see |findLargestBox3D|, and for any number of dimensions
% see |findLargestBoxND|.
%
%% Basic Usage: One 2D Matrix
%
% |findLargestBox2D| accepts a 2D logical or numeric matrix where
% TRUE/non-zero indicates usable pixels and FALSE/zero indicates
% blocked pixels. It returns the corner indices of the largest rectangles
% consisting entirely of usable pixels.
mask = false(9,9);
mask(2:3, 2:5) = true; % 2x4 = 8
bIdx = findLargestBox2D(mask)
%% Output 1: |bIdx| -- Rectangle Indices
%
% The first output |bIdx| is an *Nx4* matrix with one row for each
% rectangle found. Its columns are |[r1, r2, c1, c2]|, where:
%
% * |r1|, |r2| -- the first and last *row* indices of the rectangle.
% * |c1|, |c2| -- the first and last *column* indices of the rectangle.
%
% The rectangle spans pixels |(r1,c1)| to |(r2,c2)| inclusive.
mask(3:6, 5:6) = true; % 4x2 = 8
bIdx = findLargestBox2D(mask)
%% Output 2: |bSize| -- Rectangle Extents
%
% The second output |bSize| is an *Nx2* matrix with columns |[height,width]|
% giving the pixel extents of each rectangle found:
[bIdx,bSize] = findLargestBox2D(mask)
%% Output 3: |area| -- Rectangle Area
%
% The third output |area| is a scalar equal to |height*width|,
% which is the same value for all of the returned rectangle(s):
[bIdx,bSize,area] = findLargestBox2D(mask)
%% Output 4: |info| -- Information Structure
%
% The fourth output |info| is a structure that captures geometry and
% execution metadata. It contains the following fields:
%
% * |.options|        -- the resolved option values used.
% * |.numBoxes|       -- the number of rectangles returned.
% * |.inputFormat|    -- 'matrix', 'indices', or 'sparse'.
% * |.rowsProcessed|  -- number of mask rows visited.
% * |.timeTotal|      -- total execution time in seconds.
%
% When at least one rectangle is found, |info| contains the
% nested structure array |.box| with size *Nx1*,
% where each scalar struct gives box-specific geometric information:
[~,~,~,info] = findLargestBox2D(mask)
info.box(1)
%% Output 5: |uniA| -- Union of Rectangle Areas
%
% The union of the pixels, i.e. the total area taking overlaps into account.
% Calculating the union is memory intensive (it generates a full array).
[~,~,~,~,uniA] = findLargestBox2D(mask)
%% Input 1: Sparse Matrix
%
% For very large but sparsely populated grids, pass a sparse matrix.
% Any non-zero element is treated as usable; zero elements are blocked.
% The function processes one row at a time, so it never materialises the
% full dense matrix -- this can give significant memory savings:
mask = sparse(10000, 10000);
mask(1000:1010, 2000:2050) = 1; % 11x51 = 561
[bIdx,bSize,area] = findLargestBox2D(mask)
%% Inputs 1 & 2: Index Vectors
%
% Instead of a full matrix, you can supply two vectors of row and column
% indices of the usable pixels. This is convenient when working with the
% output of |find| and avoids constructing a large dense matrix.
% Index input is most effective when the usable pixels occupy a reasonably
% compact coordinate span. Runtime and some indexing storage depend on the
% occupied row/column spans and maximum index values, not only on the number
% of supplied coordinates.
% All output arguments are identical to the matrix-input form:
[pixR, pixC] = find(mask);
[bIdx,bSize,area] = findLargestBox2D(pixR, pixC)
%% Multiple Rectangles of Equal Largest Area
%
% Depending on the mask and the specified constraints, multiple rectangles
% may attain the same largest admissible area. By default all *N* of them are
% returned, and these rectangles may *overlap*! Enumerating and storing many
% equal-area rectangles can require substantial additional time and memory.
% Output |bIdx| will then have size *Nx4* (one row per rectangle), and
% |info.box| will be an *Nx1* struct array (one element per rectangle).
%
% Here the mask contains two rectangles both with area=20:
mask = false(10, 20);
mask(2:5, 2:6) = true; % 4x5 = 20
mask(3:7, 15:18) = true; % 5x4 = 20
[bIdx,bSize,area,info] = findLargestBox2D(mask)
%% Option |maxN| -- Limit Number of Results
%
% The |'maxN'| option sets the maximum number of equal-area rectangles
% returned. If more equal-area rectangles exist, only the first |maxN|
% encountered by the algorithm are returned. The default value |Inf| imposes
% no finite limit.
%
% For example, setting |maxN=1| returns a maximum of one rectangle:
findLargestBox2D(mask, 'maxN',Inf) % default all
findLargestBox2D(mask, 'maxN',1) % 1st rectangle only
%% Options |minArea| and |maxArea| -- Area Constraints
%
% |'minArea'| and |'maxArea'| set inclusive bounds on the area (in pixels)
% of returned rectangles. Note that rectangles may *overlap*!
mask = false(15,15);
mask(2:4, 2:6) = true; % 3x5 = 15
mask(6:9, 8:14) = true; % 4x7 = 28
mask(11:13,2:4) = true; % 3x3 = 9
findLargestBox2D(mask, 'maxArea',10)
findLargestBox2D(mask, 'maxArea',20, 'minArea',10)
%% Options |minHeight| and |maxHeight| -- Height Constraints
%
% |'minHeight'| and |'maxHeight'| restrict the number of rows the returned
% rectangle may span. This is useful when the result must fit a specific
% aspect ratio or when tall, thin rectangles are undesirable:
findLargestBox2D(mask, 'maxHeight',3)
findLargestBox2D(mask, 'minHeight',4)
%% Options |minWidth| and |maxWidth| -- Width Constraints
%
% |'minWidth'| and |'maxWidth'| restrict the number of columns the returned
% rectangle may span. These work symmetrically with the height constraints:
findLargestBox2D(mask, 'maxWidth',3)
findLargestBox2D(mask, 'minWidth',6)
%% Option |display| -- Show Function Progress
%
% The |'display'| option accepts one of the following values:
%
% * |'silent'| : no progress display.
% * |'waitbar'|: MATLAB progress bar, with estimated time remaining (ETR).
% * |'verbose'|: prints all progress in the command window, with ETR.
% * |'summary'|: prints the main steps in the command window.
%
%% Options as a Struct
%
% All options can equivalently be passed as a scalar struct whose field
% names match the option names (case-insensitive). This is convenient
% when you want to build options programmatically or share them across
% multiple calls:
opts = struct('maxN',3, 'maxWidth',3);
findLargestBox2D(mask, opts)
%% No Usable Pixels or No Valid Rectangle
%
% If the mask contains no usable pixels, or if no rectangle satisfies the
% active constraints, the function returns empty arrays for |bIdx| and
% |bSize|, zero for |area|, and an |info| struct without |info.box| field:
[bIdx,bSize,area,info] = findLargestBox2D(mask, 'minArea',99)
%% Performance Comparison Across Input Formats
%
% The three input formats (logical/numeric matrix, index vectors, sparse
% matrix) can differ substantially in memory use and runtime depending on
% mask size and density. There is no universally fastest format; the
% examples below time all three on a 9999x9999 grid with a small usable
% region so that you can observe the tradeoffs on your own hardware.
%
% All formats must produce identical results -- verified with |isequal|:
N = 9999;
% Logical matrix:
maskL = false(N, N);
maskL(432:456, 543:567) = true;
maskL(8888, 8888)       = true;
% Index vectors (from meshgrid, to avoid dependence on maskL):
[cg, rg] = meshgrid(543:567, 432:456);
pixR = [rg(:); 8888];
pixC = [cg(:); 8888];
% Sparse matrix
maskS = sparse(pixR, pixC, 1, N, N);
% Find rectangles:
[bIdxL, bSizeL, areaL, infoL] = findLargestBox2D(maskL);
[bIdxI, bSizeI, areaI, infoI] = findLargestBox2D(pixR, pixC);
[bIdxS, bSizeS, areaS, infoS] = findLargestBox2D(maskS);

isequal(bIdxL,bIdxI,bIdxS)
isequal(bSizeL,bSizeI,bSizeS)
isequal(areaL,areaI,areaS)

fprintf('%8.4f s  logical matrix\n',  infoL.timeTotal)
fprintf('%8.4f s  index vectors\n',   infoI.timeTotal)
fprintf('%8.4f s  sparse matrix\n',   infoS.timeTotal)
%
%% Interactive GUI (R2020b or later)
%
% Try the interactive GUI: select from some interesting example matrices,
% toggle values by clicking on the image, and see the rectangles!
findLargestBox2D_GUI(mask)