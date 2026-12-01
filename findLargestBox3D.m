function [bIdx,bSize,volume,info,uniV] = findLargestBox3D(mask,varargin)
% Find the largest usable axis-aligned box in a 3D boolean mask.
%
% Finds the maximum-volume axis-aligned rectangular cuboid(s) within a 3D
% boolean mask using exact slab-collapse along the smallest dimension. The
% mask uses TRUE/non-zero for usable voxels and FALSE/zero for blocked voxels.
% For each slab range, a 2D footprint is analyzed using findLargestBox2D.
% Runtime depends on the bounding span, not on the number of usable voxels.
%
%%% Syntax %%%
%
%   bIdx = findLargestBox3D(mask)
%   bIdx = findLargestBox3D(voxR,voxC,voxP)
%   bIdx = findLargestBox3D(...,<name-value options>)
%   [bIdx,bSize,volume,info,uniV] = findLargestBox3D(...)
%
%% Algorithm %%
%
% Exact slab-collapse method:
% 1. Choose the smallest dimension for slab iteration (minimize N^2 cost)
% 2. For each starting slab k1:
%    a. For each ending slab k2 >= k1:
%       - Compute 2D footprint via logical AND of slabs k1:k2
%       - Call findLargestBox2D to find max area in footprint
%       - Calculate volume = area * thickness
%       - Track global maximum
%       - Apply depth bounds and blocked-slab early exit
% 3. Map final box back to original coordinate system
%
% Core search time: O(M*N^2) where N = min dimension, M = product of the other two dimension sizes
% Working memory:   O(M) for the 2D slab footprint
%
% Size and volume constraints may add candidate-evaluation work. When the mask
% and constraints produce multiple equal-volume cuboids, enumerating and
% storing them adds result-dependent time and memory, subject to the <maxN>
% limit. For index inputs, coordinate intersection avoids a full 3D mask and
% can greatly reduce memory use when the coordinate distribution is suitable,
% but runtime still depends on coordinate span as well as the number and
% arrangement of usable voxels.
%
%% Examples %%
%
%   >> mask = false(9,9,9);
%   >> mask(2:3, 2:5, 2:4) = true; % 2x4x3
%   >> mask(3:5, 3:7, 3:6) = true; % 3x5x4
%   >> [bIdx, bSize, volume] = findLargestBox3D(mask)
%   bIdx = [3,5, 3,7, 3,6]
%   bSize = [3,5,4]
%   volume = 60
%
%   >> [voxR,voxC,voxP] = ind2sub(size(mask), find(mask));
%   >> [bIdx, bSize, volume] = findLargestBox3D(voxR,voxC,voxP)
%   bIdx = [3,5, 3,7, 3,6]
%   bSize = [3,5,4]
%   volume = 60
%
%   >> [~,~,~,info] = findLargestBox3D(mask);
%   >> info.box.height = 3
%   >> info.box.width  = 5
%   >> info.box.depth  = 4
%   >> info.box.volume = 60
%
%% Options %%
%
% The options may be supplied either
% 1) in a scalar structure, or
% 2) as a comma-separated list of name-value pairs.
%
% Field names and string values are case-insensitive. The following field
% names and values are permitted as options (**=default value):
%
% Field     | Permitted      |
% Name:     | Values:        | Description (example):
% ==========|================|=============================================
% display   | 'silent'**     | No feedback displayed.
%           | 'summary'      | Print the main steps in the command window.
%           | 'verbose'      | Print all progress in the command window.
%           | 'waitbar'      | Progress bar with estimated time remaining.
% ----------|----------------|---------------------------------------------
% maxN      | 1<=maxN<=Inf** | Maximum number of equal-volume cuboids.
% ----------|----------------|---------------------------------------------
% minVolume | **1<=minV<=Inf | The minimum cuboid volume (# of voxels).
% ----------|----------------|---------------------------------------------
% maxVolume | 1<=maxV<=Inf** | The maximum cuboid volume (# of voxels).
% ----------|----------------|---------------------------------------------
% minHeight | **1<=minH<Inf  | The minimum cuboid height (# of rows).
% ----------|----------------|---------------------------------------------
% maxHeight | 1<=maxH<=Inf** | The maximum cuboid height (# of rows).
% ----------|----------------|---------------------------------------------
% minWidth  | **1<=minW<Inf  | The minimum cuboid width (# of columns).
% ----------|----------------|---------------------------------------------
% maxWidth  | 1<=maxW<=Inf** | The maximum cuboid width (# of columns).
% ----------|----------------|---------------------------------------------
% minDepth  | **1<=minD<Inf  | The minimum cuboid depth (# of pages).
% ----------|----------------|---------------------------------------------
% maxDepth  | 1<=maxD<=Inf** | The maximum cuboid depth (# of pages).
% ----------|----------------|---------------------------------------------
%
%% Input Arguments %%
%
%   mask = 3D logical or numeric array where:
%          TRUE / non-zero == usable/empty voxel
%          FALSE / zero    == blocked/unusable voxel
%   voxR = NumericVector of M usable voxel row indices.
%   voxC = NumericVector of M usable voxel column indices.
%   voxP = NumericVector of M usable voxel page indices.
%   <name-value> optional arguments as per the "Options" table above.
%
%% Output Arguments %%
%
%   bIdx = Nx6 matrix with columns [r1,r2, c1,c2, p1,p2], the corner
%          indices of the largest cuboid(s) consisting of usable voxels, where:
%          r1,r2 = first and last row indices,
%          c1,c2 = first and last column indices,
%          p1,p2 = first and last page indices.
%          If no cuboid is found then bIdx=[].
%   bSize = Nx3 matrix with columns [h,w,d], the cuboid size(s), where:
%          h,w,d = the height, width, & depth of the cuboid(s), in voxels.
%          If no cuboid is found then bSize=[].
%   volume = Numeric scalar, the volume of the cuboid(s), in voxels.
%   info = Structure with geometry information about the k-th cuboid:
%          .box(k).indices   : same as output <bIdx> k-th row
%          .box(k).size      : same as output <bSize> k-th row
%          .box(k).volume    : same as output <volume>
%          .box(k).corners   : [r1-1/2,r2+1/2, c1-1/2,c2+1/2, p1-1/2,p2+1/2]
%          .box(k).diagonal  : distance between farthest corners
%          .box(k).center    : where the diagonals meet
%          .box(k).height    : number of voxel rows
%          .box(k).width     : number of voxel columns
%          .box(k).depth     : number of voxel pages
%          .box(k).surface   : total surface area
%          and some useful information about the function/algorithm:
%          .options       : the used option set
%          .inputFormat   : 'array' or 'indices'
%          .slabDimension : dimension used for slab iteration (1, 2, or 3)
%          .slabsProcessed: total slab pairs processed
%          .numBoxes      : number of cuboids found
%          .timeTotal     : total execution time in seconds
%          .time2DFun     : 2D function execution time in seconds
%   uniV = the union of the volumes of all returned cuboids. Calculating
%          the union is memory intensive (it generates the full array).
%
%% Dependencies %%
%
% * findLargestBox2D.m
% * MATLAB R2008b or later.
%
% See also FINDLARGESTBOX3D_GUI FINDLARGESTBOX3D_TEST
% FINDLARGESTBOX2D FINDLARGESTBOXND
% FIND IND2SUB ACCUMARRAY PERMUTE CONVHULLN ALPHASHAPE
% REGIONPROPS3 IMFILL BWLABELN BWCONNCOMP BWAREAOPEN
tic0 = tic();
uniV = 0;
bIdx = [];
bSize = [];
volume = 0;
time2D = 0;
% Release | Feature
% --------|--------
% R2016b  | string class & curly brace indexing   [only if string supplied]
% R2008b  | tic/toc with timer ID: tic0=tic(); ... toc(tic0)
% R2008a  | onCleanup
% R2008a  | assert(cond,id,fmt,args...)
% R2007a  | structfun with function handle and 'UniformOutput',false
% R2007a  | arrayfun with multiple input arrays: arrayfun(@f,A1,...,An)
% R2007a  | cellfun with 'UniformOutput',false
% R2007a  | nested functions
%
stpo = struct(... Default option values
	'display','silent', 'maxN',Inf, 'minVolume',1, 'maxVolume',Inf, ...
	'minHeight',1, 'maxHeight',Inf, 'minWidth',1, 'maxWidth',Inf, ...
	'minDepth',1, 'maxDepth',Inf);
%
%% Input Wrangling %%
%
arg = cellfun(@flb3ss2c,varargin,'UniformOutput',false);
ixc = cellfun('isclass',arg,'char') & cellfun('ndims',arg)<3 & cellfun('size',arg,1)==1;
%
if any(ixc) % options as <name-value> pairs
	ix1 = find(ixc,1,'first');
	opts = cell2struct(arg(ix1+1:2:end),arg(ix1:2:end),2);
	stpo = flb3Options(stpo,opts);
	varargin(ix1:end) = [];
elseif numel(arg) && isstruct(arg{end}) % options in a struct
	opts = structfun(@flb3ss2c,arg{end},'UniformOutput',false);
	stpo = flb3Options(stpo,opts);
	varargin(end) = [];
end
%
info = struct('options',stpo, 'slabsProcessed',0, 'numBoxes',0);
%
assert(stpo.minVolume<=stpo.maxVolume,...
	'SC:findLargestBox3D:options:InvertedVolumeValues',...
	'The minVolume (%g) must not exceed maxVolume (%g).', stpo.minVolume, stpo.maxVolume)
assert(stpo.minHeight<=stpo.maxHeight,...
	'SC:findLargestBox3D:options:InvertedHeightValues',...
	'The minHeight (%g) must not exceed maxHeight (%g).', stpo.minHeight, stpo.maxHeight)
assert(stpo.minWidth<=stpo.maxWidth,...
	'SC:findLargestBox3D:options:InvertedWidthValues',...
	'The minWidth (%g) must not exceed maxWidth (%g).', stpo.minWidth, stpo.maxWidth)
assert(stpo.minDepth<=stpo.maxDepth,...
	'SC:findLargestBox3D:options:InvertedDepthValues',...
	'The minDepth (%g) must not exceed maxDepth (%g).', stpo.minDepth, stpo.maxDepth)
assert(stpo.minHeight*stpo.minWidth*stpo.minDepth <= stpo.maxVolume,...
	'SC:findLargestBox3D:options:MinDimsExceedMaxVolume',...
	'The minHeight*minWidth*minDepth (%g) exceeds maxVolume (%g).', stpo.minHeight*stpo.minWidth*stpo.minDepth, stpo.maxVolume)
assert(stpo.maxHeight*stpo.maxWidth*stpo.maxDepth >= stpo.minVolume,...
	'SC:findLargestBox3D:options:MaxDimsBelowMinVolume',...
	'The minVolume (%g) exceeds maxHeight*maxWidth*maxDepth (%g).', stpo.minVolume, stpo.maxHeight*stpo.maxWidth*stpo.maxDepth)
%
switch numel(varargin)
	case 0
		info.inputFormat = 'array';
		isx = false;
		assert(islogical(mask)||isnumeric(mask),...
			'SC:findLargestBox3D:mask:invalidType',...
			'1st input <mask> must be a logical or numeric array.')
		assert(ndims(mask)<4,...
			'SC:findLargestBox3D:mask:invalidSize',...
			'1st input <mask> must be a 3D array.')
		assert(isreal(mask),...
			'SC:findLargestBox3D:mask:complexData',...
			'1st input <mask> must be real (not complex).')
		if isfloat(mask)
			assert(all(isfinite(mask(:))),...
				'SC:findLargestBox3D:mask:nonfiniteData',...
				'1st input <mask> must have finite values only (not Inf/NaN).')
		end
		iszV = size(mask);
		iszV(end+1:3) = 1;
	case 2
		info.inputFormat = 'indices';
		isx = true;
		voxR = flb3CheckIndex('1st','voxR',mask);
		voxC = flb3CheckIndex('2nd','voxC',varargin{1});
		voxP = flb3CheckIndex('3rd','voxP',varargin{2});
		assert(isequal(numel(voxR),numel(voxC),numel(voxP)),...
			'SC:findLargestBox3D:indices:differentLengths',...
			'Inputs <voxR>, <voxC>, & <voxP> must have the same length')
		iszV = [max(voxR), max(voxC), max(voxP)];
	otherwise
		error('SC:findLargestBox3D:unsupportedInputs',...
			'Either one 3D array (mask) or three index vectors are supported')
end
%
nTotal = prod(iszV);
%
if numel(iszV)~=3 || ~nTotal
	info.timeTotal = toc(tic0);
	return
end
%
%% Identify Smallest Dimension and Setup Iteration %%
%
[~,idm] = min(iszV);
info.slabDimension = idm;
%
% Determine permutation to move smallest dimension to position 3
% idmPerm maps original positions to permuted positions
idmPerm = [1:idm-1, idm+1:3, idm];
% invPerm maps permuted positions back to original positions
invPerm = idmPerm;
invPerm(idmPerm) = 1:3;
%
% Size in permuted space (smallest dimension is now in position 3)
jszV = iszV(idmPerm);
jszR = jszV(1);
jszC = jszV(2);
jszP = jszV(3);
%
% For index inputs, organize voxels by slab
if isx
	% Determine which original coordinate corresponds to slab dimension
	vxAll = {voxR, voxC, voxP};
	vxDim1 = vxAll{idmPerm(1)}; % First dimension in 2D slice
	vxDim2 = vxAll{idmPerm(2)}; % Second dimension in 2D slice
	vxSlab = vxAll{idmPerm(3)}; % The dimension to iterate through
	%
	% Organize indices by slab for fast lookup: the unique [dim1,dim2] rows of every slab
	tmp = 1:numel(vxSlab);
	slabIdx = accumarray(vxSlab, tmp(:), [jszP,1], @(x){unique([vxDim1(x),vxDim2(x)],'rows')}, {zeros(0,2)});
end
%
%% Display Setup %%
%
wsvs = strcmpi(stpo.display,'verbose') + ...-1:waitbar 1:verbose 2:summary
	2*strcmpi(stpo.display,'summary') - strcmpi(stpo.display,'waitbar');
%
if wsvs
	mfnm = mfilename();
	tItr = jszP * (jszP + 1) / 2;
	if wsvs>0
		fprintf('%s:  Starting ...\n',mfnm)
	end
	if wsvs<0
		wBar = waitbar(0,'Starting ...','Name',mfnm);
		wBCU = onCleanup(@()flb3wbDelete(wBar));
	end
end
%
%% Histogram-Based Box Finding via Slab Collapse %%
%
slabCnt = 0;
bestVol = 0;
bestBox = nan(0,6); % [r1,r2,c1,c2,s1,s2] in permuted space
%
tempMin = [stpo.minHeight, stpo.minWidth, stpo.minDepth];
tempMax = [stpo.maxHeight, stpo.maxWidth, stpo.maxDepth];
slabMin = tempMin(idmPerm(3));
slabMax = tempMax(idmPerm(3));
%
opts2D = struct('display','silent', 'maxN',stpo.maxN,...
	'minHeight',tempMin(idmPerm(1)), 'maxHeight',tempMax(idmPerm(1)),...
	'minWidth', tempMin(idmPerm(2)), 'maxWidth', tempMax(idmPerm(2)));
%
% The 2D function rejects size limits that contradict its area limits
minDims2 = opts2D.minHeight * opts2D.minWidth;
maxDims2 = opts2D.maxHeight * opts2D.maxWidth;
%
for ii = 1:jszP
	%
	% Initialize slab accumulator
	if isx % indices
		slabCoords = slabIdx{ii};
	else % logical or numeric
		slab = true(jszR,jszC);
	end
	%
	% Apply maxDepth constraint: do not extend slabs beyond max depth
	for jj = ii:min(jszP,ii+slabMax-1)
		slabCnt = slabCnt + 1;
		thickness = jj - ii + 1;
		%
		if abs(wsvs)==1
			nItr = (ii-1) * (2*jszP - ii + 2) / 2 + (jj - ii);
			tETR = flb3TimeText(toc(tic0)*(tItr-nItr)./nItr);
			tTmp = sprintf('%d of %d    ETR: %s', nItr+1, tItr, tETR);
			if wsvs>0
				fprintf('%s:  %s\n',mfnm, tTmp)
			end
			if wsvs<0
				waitbar(nItr./tItr, wBar, tTmp)
			end
		end
		%
		if isx % indices
			%
			% Intersect the footprint with the coordinates of slab jj
			if jj>ii
				slabCoords = intersect(slabCoords,slabIdx{jj},'rows');
			end
			%
			if isempty(slabCoords)
				break % Footprint contains no usable voxels
			end
			%
		else % logical or numeric
			%
			% Extract jj-th slab from original mask and permute
			switch idm
				case 1 % Iterating through rows
					slice2D = permute(mask(jj,:,:),[2,3,1]);
				case 2 % Iterating through columns
					slice2D = permute(mask(:,jj,:),[1,3,2]);
				case 3 % Iterating through pages
					slice2D = mask(:,:,jj);
			end
			%
			% Accumulate via logical AND
			slab = slab & logical(slice2D);
			%
			if ~any(slab(:))
				break % Footprint contains no usable voxels
			end
			%
		end
		%
		% Apply minDepth constraint: skip 2D call if not thick enough yet
		if thickness < slabMin
			continue
		end
		%
		% Compute 2D area bounds from volume constraints and slab thickness
		minArea2 = ceil(stpo.minVolume / thickness);
		maxArea2 = floor(stpo.maxVolume / thickness);
		if minArea2>maxArea2 || minDims2>maxArea2 || maxDims2<minArea2
			continue % Cannot satisfy volume constraints at this thickness
		end
		%
		% Build options for findLargestBox2D call
		opts2D.minArea = minArea2;
		opts2D.maxArea = maxArea2;
		%
		% Pass to 2D function
		tic2 = tic();
		if isx % indices
			[bIdx2,~,area2] = findLargestBox2D(slabCoords(:,1),slabCoords(:,2),opts2D);
		else % logical or numeric
			[bIdx2,~,area2] = findLargestBox2D(slab,opts2D);
		end
		time2D = time2D + toc(tic2);
		%
		if ~area2
			continue
		end
		%
		% Calculate volume
		tempVol = area2 * thickness;
		%
		bIdx2(:,5) = ii;
		bIdx2(:,6) = jj;
		%
		if tempVol > bestVol % Update best if larger volume
			bestVol = tempVol;
			bestBox = bIdx2;
		elseif tempVol == bestVol && size(bestBox,1) < stpo.maxN
			bestBox = [bestBox;bIdx2]; %#ok<AGROW>
			if size(bestBox,1) > stpo.maxN % Trim to maxN
				bestBox = bestBox(1:stpo.maxN,:);
			end
		end
		%
	end
	%
end
%
%% Outputs %%
%
if wsvs>0
	fprintf('%s:  Generating outputs...\n', mfnm)
end
if wsvs<0
	waitbar(1, wBar, 'Generating outputs...')
end
%
volume = bestVol;
%
if volume
	bIdx = reshape(bestBox,[],2,3);
	bIdx = bIdx(:,:,invPerm);
	bIdx = reshape(bIdx,[],6);
	bR1 = bIdx(:,1);
	bR2 = bIdx(:,2);
	bC1 = bIdx(:,3);
	bC2 = bIdx(:,4);
	bP1 = bIdx(:,5);
	bP2 = bIdx(:,6);
	bHt = bR2 - bR1 + 1;
	bWd = bC2 - bC1 + 1;
	bDp = bP2 - bP1 + 1;
	bSize = [bHt,bWd,bDp];
	%
	if nargout>3
		info.numBoxes = numel(bR1);
		info.box = arrayfun(@flb3Geometry, bR1,bR2,bC1,bC2,bP1,bP2,bHt,bWd,bDp);
		%
		if nargout>4
			r0 = min(bR1);
			c0 = min(bC1);
			p0 = min(bP1);
			unionMask = false(max(bR2)-r0+1, max(bC2)-c0+1, max(bP2)-p0+1);
			for bi = 1:numel(bR1)
				unionMask(bR1(bi)-r0+1:bR2(bi)-r0+1, bC1(bi)-c0+1:bC2(bi)-c0+1, bP1(bi)-p0+1:bP2(bi)-p0+1) = true;
			end
			uniV = nnz(unionMask);
		end
	end
end
%
info.slabsProcessed = slabCnt;
info.time2DFun = time2D;
info.timeTotal = toc(tic0);
%
if wsvs>0
	fprintf('%s:  Completed in %s\n', mfnm, flb3TimeText(info.timeTotal))
end
%
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%findLargestBox3D
function flb3wbDelete(wb)
try %#ok<TRYNC>
	delete(wb)
end
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%flb3wbDelete
function out = flb3CheckIndex(ord,anm,inp)
assert(isnumeric(inp)&&isreal(inp)&&(isvector(inp)||isequal(inp,[])),...
	sprintf('SC:findLargestBox3D:%s:notRealNumericVector',anm),...
	'%s input <%s> must be a real numeric vector',ord,anm)
assert(all(isfinite(inp)),...
	sprintf('SC:findLargestBox3D:%s:nonfiniteValues',anm),...
	'%s input <%s> must not contain Inf/Nan values',ord,anm)
assert(isinteger(inp) || all(fix(inp)==inp),...
	sprintf('SC:findLargestBox3D:%s:fractionalValues',anm),...
	'%s input <%s> must not contain fractional values',ord,anm)
assert(all(inp>0),...
	sprintf('SC:findLargestBox3D:%s:nonpositiveValues',anm),...
	'%s input <%s> must not contain zero/negative values',ord,anm)
out = double(inp(:));
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%flb3CheckIndex
function ss = flb3Geometry(bR1,bR2,bC1,bC2,bP1,bP2,bHt,bWd,bDp)
% Return basic geometry information about the provided cuboid.
ss = struct('indices',[bR1,bR2,bC1,bC2,bP1,bP2], 'size',[bHt,bWd,bDp]); % 1x6, 1x3
ss.corners = [bR1-0.5,bR2+0.5, bC1-0.5,bC2+0.5, bP1-0.5,bP2+0.5]; % 1x6
ss.center  = ss.corners*[1,0,0; 1,0,0; 0,1,0; 0,1,0; 0,0,1; 0,0,1]./2; % 1x3
ss.height = bHt;
ss.width  = bWd;
ss.depth  = bDp;
ss.volume = bHt * bWd * bDp;
ss.surface  = 2*(bHt*bWd + bHt*bDp + bWd*bDp);
ss.diagonal = hypot(hypot(bHt,bWd),bDp);
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%flb3Geometry
function str = flb3TimeText(toa)
if ~isfinite(toa)
	str = 'TBD...';
	return
end
dpf = 1e2;
spl = [0,0,0,ceil(toa*dpf)./dpf]; % s.f
spl(3:4) = flb3FixRem(spl(4),60); % m:s
spl(2:3) = flb3FixRem(spl(3),60); % h:m
spl(1:2) = flb3FixRem(spl(2),24); % d:h
idx = spl~=0 | [false(1,3),~any(spl)];
spl(2,:) = 'dhms';
str = sprintf('%g%c',spl(:,idx));
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%flb3TimeText
function V = flb3FixRem(N,D)
V = [fix(N./D),rem(N,D)];
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%flb3FixRem
function stpo = flb3Options(stpo,opts)
% Options check: only supported fieldnames with suitable option values.
%
dfc = fieldnames(stpo);
ofc = fieldnames(opts);
%
for k = 1:numel(ofc)
	ofn = ofc{k};
	dix = strcmpi(ofn,dfc);
	oix = strcmpi(ofn,ofc);
	if ~any(dix)
		dfs = sort(dfc);
		ont = sprintf(', <%s>',dfs{:});
		error('SC:findLargestBox3D:options:UnknownOptionName',...
			'Unknown option: <%s>.\nOptions are:%s.',ofn,ont(2:end))
	elseif nnz(oix)>1
		dnt = sprintf(', <%s>',ofc{oix});
		error('SC:findLargestBox3D:options:DuplicateOptionNames',...
			'Duplicate option names:%s.',dnt(2:end))
	end
	arg = opts.(ofn);
	dfn = dfc{dix};
	switch dfn
		case {'maxVolume','maxHeight','maxWidth','maxDepth','maxN'}
			flb3Scalar(@le,8804)
		case {'minVolume','minHeight','minWidth','minDepth'}
			flb3Scalar(@lt,60)
		case 'display'
			flb3String('silent','summary','verbose','waitbar')
		otherwise
			error('SC:findLargestBox3D:options:MissingCase','Please report this bug.')
	end
	stpo.(dfn) = arg;
end
%
%% Nested Functions %%
%
	function flb3String(varargin) % text.
		if ~(ischar(arg)&&ndims(arg)<3&&size(arg,1)==1&&any(strcmpi(arg,varargin))) %#ok<ISMAT>
			tmp = sprintf(', "%s"',varargin{:});
			error(sprintf('SC:findLargestBox3D:%s:UnknownValue',dfn),...
				'The <%s> value must be one of:%s.',dfn,tmp(2:end));
		end
		arg = lower(arg);
	end
	function flb3Scalar(fnh,utf)
		assert(isnumeric(arg)&&isscalar(arg),...
			sprintf('SC:findLargestBox3D:%s:NotScalarNumeric',dfn),...
			'The <%s> value must be a scalar numeric.',dfn)
		assert(isreal(arg),...
			sprintf('SC:findLargestBox3D:%s:NotRealNumeric',dfn),...
			'The <%s> value cannot be complex. Input: %g%+gi',dfn,real(arg),imag(arg))
		assert(arg>0 && fnh(arg,Inf),...
			sprintf('SC:findLargestBox3D:%s:OutOfRange',dfn),...
			'The <%s> value must be 1\x2264%s%cInf. Input: %g',dfn,dfn,utf,arg)
		assert(fix(arg)==arg,...
			sprintf('SC:findLargestBox3D:%s:NotWholeNumeric',dfn),...
			'The <%s> value must be a whole number. Input: %g',dfn,arg)
		arg = double(arg);
	end
%
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%flb3Options
function arr = flb3ss2c(arr)
% If scalar string then extract the character vector, otherwise data is unchanged.
if isa(arr,'string') && isscalar(arr)
	arr = arr{1};
end
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%flb3ss2c
% Copyright (c) 2026 Stephen Cobeldick
%
% Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the "Software"), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions:
%
% The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.
%
% THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%license