%% |FINDLARGESTBOXND| User Guide
%
% The function |findLargestBoxND| finds the maximum-hypervolume axis-aligned
% box(es) consisting entirely of usable elements in an N-D boolean mask.
% TRUE/non-zero values are usable and FALSE/zero values are blocked.
%
% The mask can be provided either as a logical/numeric array with two or
% more dimensions, or as one vector of element indices for each dimension.
% Optional name-value arguments allow the user to specify the maximum number
% of matches, as well as limits on the box size(s) and hypervolume(s).
%
% Coordinates and size-vector elements are always returned in the order in
% which the dimensions were supplied. The function is exact and does not
% use approximations.
% 
% For 2D and 3D masks see also |findLargestBox2D| and |findLargestBox3D|
% respectively, which are specialised for those use-cases.
%
%% Basic Usage: One ND Array
%
% Each row of |bIdx| represents one box, and gives that box's first and
% last indices in each dimension (compare with the mask indices):
mask = false(6,7,5);
mask(2:5,2:6,2:4) = true; % 4x5x3 = 60
bIdx = findLargestBoxND(mask)
%% Output 1: |bIdx| -- Box Indices
%
% The first output |bIdx| is an *Nx(Dx2)* matrix with one row for each
% hyperrectangle found. Its columns are |[r1, r2, c1, c2, etc.]|, where:
%
% * |r1|, |r2| -- the first and last *row* indices of the hyperrectangle.
% * |c1|, |c2| -- the first and last *column* indices of the hyperrectangle.
% * etc. for all higher dimensions.
%
% Every index interval is inclusive of those indices.
mask = false(6,7,5,4);
mask(2:5,2:6,2:4,1:3) = true; % 4x5x3x3 = 180
bIdx = findLargestBoxND(mask)
%% Output 2: |bSize| -- Box Extents
%
% The second output |bSize| is an *NxD* matrix with columns
% |[height,width,etc.]| giving the extents of each hyperrectangle found:
[bIdx,bSize] = findLargestBoxND(mask)
%% Output 3: |hyperVol| -- Number of Elements
%
% The third output |hyperVol| is a scalar equal to |height*width*...etc.|
% (in other words the product of |bSize|, the hypervolume),
% which is the same value for all of the returned hyperrectangle(s):
[bIdx,bSize,hVol] = findLargestBoxND(mask)
%% Output 4: |info| -- Information Structure
%
% The fourth output |info| is a structure that captures geometry and
% execution metadata. It contains the following fields:
%
% * |.options|         -- the resolved option values used.
% * |.numBoxes|        -- the number of boxes returned.
% * |.inputFormat|     -- 'array' or 'indices'.
% * |.numDimensions|   -- the number of dimensions.
% * |.rangesProcessed| -- number of coordinate ranges processed.
% * |.timeTotal|       -- total execution time in seconds.
%
% When at least one hyperrectangle is found, |info| contains the
% nested structure array |.box| with size *Nx1*,
% where each scalar struct gives box-specific geometric information:
[~,~,~,info] = findLargestBoxND(mask)
info.box(1)
%% Output 5: |uniHV| -- Union of Hypervolumes
%
% The fifth output is the number of distinct elements covered by all
% returned boxes, i.e. the total hypervolume taking overlaps into account.
% Calculating the union is memory intensive (it generates a full array).
[~,~,~,~,uniHV] = findLargestBoxND(mask)
%% Inputs 1 to D: Index Vectors
%
% Instead of a full logical array, supply one vector of usable-element
% indices for each dimension (at least two vectors must be provided).
% The k-th elements of all vectors together identify one usable element.
% The vectors may be rows or columns, need not be sorted, and duplicated
% elements do not change the result.
%
% The index form is useful when relatively few usable elements occupy a
% reasonably compact part of the coordinate space. The function stays
% coordinate-based during the recursion and avoids a full N-D mask until the
% terminal 2D stage, but range iteration and terminal 2D matrix sizes still
% depend on occupied coordinate spans.
%
% Convert a full mask to index vectors using |find| and |ind2sub|.
% All outputs are identical to the array-input form:
mask = false(5,6,4,3);
mask(2:4,2:5,1:3,2:3) = true; % 3x4x3x2 = 72
[x1,x2,x3,x4] = ind2sub(size(mask),find(mask));
[bIdx,bSize,hVol] = findLargestBoxND(x1,x2,x3,x4)
%% Multiple Boxes of Equal Largest Hypervolume
%
% Depending on the mask and the specified constraints, multiple
% hyperrectangles may attain the same largest admissible hypervolume. By
% default all of them are returned, and they may *overlap*! Enumerating and
% storing many equal-hypervolume hyperrectangles can require substantial
% additional time and memory. Output |bIdx| then has one row per
% hyperrectangle. Here the mask contains two hyperrectangles both with
% hypervolume=12:
mask = false(3,10);
mask(:,1:4) = true;
mask(:,7:10) = true;
[bIdx,bSize,hVol] = findLargestBoxND(mask)
%% Option |maxN| -- Limit Number of Results
%
% The |'maxN'| option sets the maximum number of equal-hypervolume
% hyperrectangles returned. If more equal-hypervolume hyperrectangles exist,
% only the first |maxN| encountered by the algorithm are returned. The default
% value |Inf| imposes no finite limit:
findLargestBoxND(mask, 'maxN',Inf) % default all
findLargestBoxND(mask, 'maxN',1)   % one box only
%% Options |minSize| and |maxSize| -- Size Constraints
%
% |'minSize'| and |'maxSize'| set inclusive limits on the extents of the
% returned boxes. Each may be a scalar, which applies to every dimension,
% or a vector with one element for each dimension.
%
% Here the limits are from 2 to 4 elements along dimension 1, from 3 to 5
% along dimension 2, and from 1 to 2 along dimension 3:
mask = true(5,6,4);
[bIdx,bSize,hVol] = findLargestBoxND(mask, 'minSize',[2,3,1], 'maxSize',[4,5,2])
%% Short Constraint Vectors
%
% Vectors that are shorter than the number of dimensions constrain the
% specified dimensions only. The remaining dimensions are unconstrained
% (their minimum is 1 and their maximum is Inf). Thus |maxSize=[Inf,3]|
% places no limit on dimensions 1 and 3, and limits the box extent along
% dimension 2 to three elements.
[bIdx,bSize,hVol] = findLargestBoxND(mask, 'maxSize',[Inf,3])
%% Options |minHV| and |maxHV| -- Hypervolume Constraints
%
% |'minHV'| and |'maxHV'| set inclusive limits on the hypervolume (number
% of elements) of the returned boxes:
[bIdx,bSize,hVol] = findLargestBoxND(mask, 'minHV',20, 'maxHV',30, 'maxN',1)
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
opts = struct('maxSize',[3,Inf], 'maxHV',10, 'maxN',1);
[bIdx,bSize,hVol] = findLargestBoxND(true(5,6),opts)
%% No Usable Elements or No Valid Hyperrectangle
%
% If the mask contains no usable elements, or if no hyperrectangle
% satisfies the provided constraints, then |bIdx| and |bSize| are empty,
% |hyperVol| is zero, and |info| has no |.box| field:
x1 = zeros(0,1);
x2 = zeros(0,1);
x3 = zeros(0,1);
[bIdx,bSize,hVol] = findLargestBoxND(x1,x2,x3)
%% Trailing Singleton Dimensions
%
% MATLAB does not keep explicit trailing singleton dimensions in |size|,
% but a longer constraint vector explicitly requests them. Here a 2D mask
% is treated as having four dimensions, so |bIdx| has eight columns:
mask = true(2,3);
[bIdx,bSize,hVol] = findLargestBoxND(mask, 'minSize',[1,1,1,1], 'maxSize',[Inf,Inf,1,1])