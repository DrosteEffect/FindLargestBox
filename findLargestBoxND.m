function [bIdx,bSize,hyperVol,info,uniHV] = findLargestBoxND(mask,varargin)
% Find the largest usable axis-aligned hyperrectangle in an ND boolean mask.
%
% Finds the maximum-hypervolume axis-aligned hyperrectangle(s) within an
% N-dimensional boolean mask using an exact recursive slab-collapse
% algorithm. Array input remains array-based throughout. Index-vector
% input remains coordinate-based until the final 2D matrix is created. It
% avoids a full N-D mask until that terminal stage, but range iteration and
% terminal 2D matrix sizes still depend on the occupied coordinate spans.
%
%%% Syntax %%%
%
%   bIdx = findLargestBoxND(mask)
%   bIdx = findLargestBoxND(idx1,...,idxN)
%   bIdx = findLargestBoxND(...,<name-value options>)
%   [bIdx,bSize,hyperVol,info,uniHV] = findLargestBoxND(...)
%
%% Algorithm %%
%
% Recursive slab-collapse method:
% 1. Permute the dimensions once, in ascending order of their sizes,
% 2. Intersect every permitted contiguous range of slices,
% 3. Recurse on the resulting (N-1)-dimensional footprint,
% 4. Materialize index input only when two coordinates remain,
% 5. Use histogram-based 2D terminal kernel on the two largest dimensions,
% 6. Retain the globally largest admissible hyperrectangle(s),
% 7. Undo the permutation of the dimensions.
%
% An estimate of the algorithm complexity, where:
% M = product of the two largest dimension sizes, and
% S = product of all other dimension sizes, then:
% Core search time: O(M*S^2)
% Working memory:   O(M*S) for the permuted mask (if the dimensions were reordered)
%
% Size and hypervolume constraints may add candidate-evaluation work. When the
% mask and constraints produce multiple equal-hypervolume hyperrectangles,
% enumerating and storing them adds result-dependent time and memory, subject
% to the <maxN> limit.
%
%% Examples %%
%
%   >> mask = false(9,9,9);
%   >> mask(2:3, 2:5, 2:4) = true; % 2x4x3
%   >> mask(3:5, 3:7, 3:6) = true; % 3x5x4
%   >> [bIdx, bSize, hVol] = findLargestBoxND(mask)
%   bIdx = [3,5, 3,7, 3,6]
%   bSize = [3,5,4]
%   hVol = 60
%
%   >> [idxR,idxC,idxP] = ind2sub(size(mask), find(mask));
%   >> [bIdx, bSize, hVol] = findLargestBoxND(idxR,idxC,idxP)
%   bIdx = [3,5, 3,7, 3,6]
%   bSize = [3,5,4]
%   hVol = 60
%
%   >> mask = false(9,9);
%   >> mask(2:5, 2:3) = true; % 4x2
%   >> mask(5:7, 3:8) = true; % 3x6
%   >> [bIdx, bSize, hVol] = findLargestBoxND(mask)
%   bIdx = [5,7, 3,8]
%   bSize = [3,6]
%   hVol = 18
%
%   >> mask = false(5,5,5,5);
%   >> mask(2:4, 2:3, 2:5, 1:3) = true; % 3x2x4x3
%   >> [bIdx, bSize, hVol] = findLargestBoxND(mask)
%   bIdx = [2,4, 2,3, 2,5, 1,3]
%   bSize = [3,2,4,3]
%   hVol = 72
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
% Field     | Permitted       |
% Name:     | Values:         | Description (example):
% ==========|=================|============================================
% display   | 'silent'**      | No feedback displayed.
%           | 'summary'       | Print the main steps in the command window.
%           | 'verbose'       | Print all progress in the command window.
%           | 'waitbar'       | Progress bar with estimated time remaining.
% ----------|-----------------|--------------------------------------------
% maxN      | 1<=maxN<=Inf**  | Maximum number of equal-hypervolume hyperrectangles.
% ----------|-----------------|--------------------------------------------
% minHV     | **1<=minHV<Inf  | The minimum hypervolume (# of elements).
% ----------|-----------------|--------------------------------------------
% maxHV     | 1<=maxHV<=Inf** | The maximum hypervolume (# of elements).
% ----------|-----------------|--------------------------------------------
% minSize   | **1<=minS<Inf   | The minimum box size for each dimension.
% ----------|-----------------|--------------------------------------------
% maxSize   | 1<=maxS<=Inf**  | The maximum box size for each dimension.
%
% The <minSize> and <maxSize> values may be positive whole numeric scalars
% or vectors. A scalar applies to every dimension. Vector elements specify
% the sizes of the corresponding dimensions. Shorter vectors are padded
% with trailing neutral values: 1 for <minSize> and Inf for <maxSize>.
%
%% Input Arguments %%
%
%   mask = Logical or numeric array where:
%          TRUE / non-zero == usable/empty element
%          FALSE / zero    == blocked/unusable element
%   idxK = NumericVector of M usable element indices in the K-th dimension.
%          All index vectors <idx1,...,idxN> must have the same length.
%          Two or more index vectors must be provided.
%   <name-value> optional arguments as per the "Options" table above.
%
%% Output Arguments %%
%
%   bIdx = Nx(2*D) matrix with columns [x11,x12,...xd1,xd2,...xD1,xD2],
%          the corner indices of the largest hyperrectangle(s) consisting
%          of usable elements, where:
%          xd1 = first indices in the d-th dimension.
%          xd2 = last indices in the d-th dimension.
%          If no hyperrectangle is found then bIdx=[].
%   bSize = NxD matrix with columns [s1,...sd,...sD], the hyperrectangle
%          size(s), where sd = the size in the d-th dimension.
%          If no hyperrectangle is found then bSize=[].
%   hyperVol = Numeric scalar, the hypervolume of the hyperrectangle(s).
%   info = Structure with geometry information about the k-th hyperrectangle:
%          .box(k).indices  : same as output <bIdx> k-th row
%          .box(k).size     : same as output <bSize> k-th row
%          .box(k).hyperVol : same as output <hyperVol>
%          .box(k).corners  : [x11-1/2,x12+1/2,...,xD1-1/2,xD2+1/2]
%          .box(k).diagonal : distance between farthest corners
%          .box(k).center   : where the diagonals meet
%          .box(k).hyperSurf: hypersurface of the hyperrectangle.
%          and some useful information about the function/algorithm:
%          .options         : the used option set
%          .inputFormat     : 'array' or 'indices'
%          .numDimensions   : number of dimensions
%          .rangesProcessed : number of coordinate ranges processed
%          .numBoxes        : number of hyperrectangles found
%          .timeTotal       : total execution time in seconds
%   uniHV = the union of the hypervolume of all returned hyperrectangles.
%          Calculating the union is memory intensive (it generates the full array).
%
%% Dependencies %%
%
% * MATLAB R2008b or later.
%
% See also FINDLARGESTBOX2D FINDLARGESTBOX3D
% FIND IND2SUB SUB2IND NDGRID ACCUMARRAY PERMUTE CONVHULLN
% BWCONNCOMP BWAREAOPEN IMFILL
tic0 = tic();
hyperVol = 0;
bIdx = [];
bSize = [];
uniHV = 0;
rangeCnt = 0;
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
	'display','silent', 'maxN',Inf, 'minHV',1,'maxHV',Inf,...
	'minSize',1,'maxSize',Inf);
%
%% Input Wrangling %%
%
arg = cellfun(@flbnss2c,varargin,'UniformOutput',false);
ixc = cellfun('isclass',arg,'char') & cellfun('ndims',arg)<3 & cellfun('size',arg,1)==1;
%
if any(ixc) % options as <name-value> pairs
	ix1 = find(ixc,1,'first');
	opts = cell2struct(arg(ix1+1:2:end),arg(ix1:2:end),2);
	stpo = flbnOptions(stpo,opts);
	varargin(ix1:end) = [];
elseif numel(arg) && isstruct(arg{end}) % options in a struct
	opts = structfun(@flbnss2c,arg{end},'UniformOutput',false);
	stpo = flbnOptions(stpo,opts);
	varargin(end) = [];
end
%
info = struct('options',stpo, 'rangesProcessed',0, 'numBoxes',0);
%
isx = ~isempty(varargin);
%
if isx % indices
	info.inputFormat = 'indices';
	idxC = [{mask},varargin];
	iszD = numel(idxC);
	for k = 1:iszD
		idxC{k} = flbnCheckIndex(flbnOrdinal(k),sprintf('idx%d',k),idxC{k});
	end
	idxN = cellfun('prodofsize',idxC);
	assert(all(idxN==idxN(1)),...
		'SC:findLargestBoxND:indices:differentLengths',...
		'All index-vector inputs must have the same length.')
	if idxN(1)
		idxM = unique(horzcat(idxC{:}),'rows');
		iszV = max(idxM,[],1);
	else
		idxM = zeros(0,iszD);
		iszV = zeros(1,iszD);
	end
else % logical or numeric
	info.inputFormat = 'array';
	assert(islogical(mask)||isnumeric(mask),...
		'SC:findLargestBoxND:mask:invalidType',...
		'1st input <mask> must be a logical or numeric array.')
	assert(isreal(mask),...
		'SC:findLargestBoxND:mask:complexData',...
		'1st input <mask> must be real (not complex).')
	if isfloat(mask)
		assert(all(isfinite(mask(:))),...
			'SC:findLargestBoxND:mask:nonfiniteData',...
			'1st input <mask> must have finite values only (not Inf/NaN).')
	end
	iszD = ndims(mask);
	iszV = size(mask);
	mask = logical(mask);
end
%
maxD = max([iszD,numel(stpo.minSize),numel(stpo.maxSize)]);
stpo.minSize = flbnSizeOption(stpo.minSize,maxD,1);
stpo.maxSize = flbnSizeOption(stpo.maxSize,maxD,Inf);
minSz = stpo.minSize;
maxSz = stpo.maxSize;
minHV = stpo.minHV;
maxHV = stpo.maxHV;
maxN  = stpo.maxN;
iszV(end+1:maxD) = 1;
%
assert(minHV<=maxHV,...
	'SC:findLargestBoxND:options:InvertedHyperVolValues',...
	'The minHV (%g) must not exceed maxHV (%g).',minHV,maxHV)
assert(all(minSz<=maxSz),...
	'SC:findLargestBoxND:options:InvertedSizeValues',...
	'Each minSize value must not exceed its corresponding maxSize value.')
assert(prod(minSz)<=maxHV,...
	'SC:findLargestBoxND:options:MinSizeExceedsMaxHV',...
	'The product of minSize (%g) exceeds maxHV (%g).',prod(minSz),maxHV)
assert(prod(maxSz)>=minHV,...
	'SC:findLargestBoxND:options:MaxSizeBelowMinHV',...
	'The minHV (%g) exceeds the product of maxSize (%g).',minHV,prod(maxSz))
%
info.options = stpo;
info.numDimensions = maxD;
%
if any(minSz>iszV(:)) || (isx && isempty(idxM)) || (~isx && ~any(mask(:)))
	info.timeTotal = toc(tic0);
	return
end
%
%% Dimension Order %%
%
% Permute once so that the two largest dimensions are the terminal 2D pair.
% dimPerm maps original positions to permuted positions
[~,dimPerm] = sort(iszV);
% invPerm maps permuted positions back to original positions
invPerm = dimPerm;
invPerm(dimPerm) = 1:maxD;
%
minSz = minSz(dimPerm);
maxSz = maxSz(dimPerm);
%
if isx % indices
	idxM = [idxM,ones(size(idxM,1),maxD-iszD)];
	idxM = idxM(:,dimPerm);
else % logical or numeric
	mask = permute(mask,dimPerm);
end
%
%% Display Setup %%
%
wsvs = strcmpi(stpo.display,'verbose') + ...-1:waitbar 1:verbose 2:summary
	2*strcmpi(stpo.display,'summary') - strcmpi(stpo.display,'waitbar');
%
if wsvs
	mfnm = mfilename();
	if wsvs>0
		fprintf('%s:  Starting ...\n',mfnm)
	end
	if wsvs<0
		wBar = waitbar(0,'Starting ...','Name',mfnm);
		wBCU = onCleanup(@()flbnwbDelete(wBar));
	end
end
%
%% Recursive Box Finding %%
%
tempBox = zeros(1,2*maxD);
if isx % indices
	flbnIndexRec(1,idxM,1)
else % logical or numeric
	flbnArrayRec(1,mask,1)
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
if hyperVol
	bIdx = reshape(bIdx,[],2,maxD);
	bIdx = bIdx(:,:,invPerm);
	bIdx = reshape(bIdx,[],2*maxD);
	bSize = bIdx(:,2:2:end) - bIdx(:,1:2:end) + 1;
	%
	if nargout>3
		info.numBoxes = size(bIdx,1);
		info.box = arrayfun(@(k)flbnGeometry(bIdx(k,:),bSize(k,:)), (1:size(bIdx,1)).');
		%
		if nargout>4
			x0 = min(bIdx(:,1:2:end),[],1);
			x1 = max(bIdx(:,2:2:end),[],1);
			unionMask = false(x1-x0+1);
			for bi = 1:size(bIdx,1)
				sub = arrayfun(@(a,b,c)(a-c+1):(b-c+1),...
					bIdx(bi,1:2:end),bIdx(bi,2:2:end),x0,'UniformOutput',false);
				unionMask(sub{:}) = true;
			end
			uniHV = nnz(unionMask);
		end
	end
end
%
info.rangesProcessed = rangeCnt;
info.timeTotal = toc(tic0);
%
if wsvs>0
	fprintf('%s:  Completed in %s\n', mfnm, flbnTimeText(info.timeTotal))
end
%
%% Nested Functions %%
%
	function flbnArrayRec(dimA,msk,mult)
		% Array input remains array-based throughout the recursion.
		if dimA>=maxD-1
			flbn2D(dimA,msk,mult,[0,0])
			return
		end
		nowS = size(msk);
		nowS(end+1:maxD-dimA+1) = 1;
		used = any(reshape(msk,nowS(1),[]),2);
		lo = find(used,1,'first');
		hi = find(used,1,'last');
		if isempty(lo)
			return
		end
		msk = msk(lo:hi,:);
		offset = lo - 1;
		nowS(1) = hi - lo + 1;
		minLen = minSz(dimA);
		maxLen = min(maxSz(dimA),nowS(1));
		if minLen>maxLen
			return
		end
		nxtSz = nowS(2:end);
		for first = 1:(nowS(1)-minLen+1)
			if dimA==1
				flbnProgress(first-1,nowS(1)-minLen+1)
			end
			slab = true(nxtSz);
			for last = first:min(nowS(1),first+maxLen-1)
				rangeCnt = rangeCnt + 1;
				slab = slab & reshape(msk(last,:),nxtSz);
				if ~any(slab(:))
					break
				end
				len = last - first + 1;
				if len<minLen
					continue
				end
				nxtMult = mult*len;
				if ceil(minHV/nxtMult)>floor(maxHV/nxtMult)
					continue
				end
				tempBox(2*dimA-[1,0]) = [first+offset,last+offset];
				flbnArrayRec(dimA+1,slab,nxtMult)
			end
		end
	end
%
	function flbnIndexRec(dimI,xyz,mult)
		% Index input remains coordinate-based until the 2D terminal stage.
		if dimI>=maxD-1
			minX = min(xyz,[],1);
			maxX = max(xyz,[],1);
			sz2  = maxX - minX + 1;
			msk2 = false(sz2);
			lin  = sub2ind(sz2,xyz(:,1)-minX(1)+1,xyz(:,2)-minX(2)+1);
			msk2(lin) = true;
			flbn2D(dimI,msk2,mult,minX-1)
			return
		end
		% Split the coordinates by slice: unique remaining coordinates of each slice
		vals = unique(xyz(:,1));
		lo   = vals(1);
		hi   = vals(end);
		tmp  = 1:size(xyz,1);
		slabIdx = accumarray(xyz(:,1)-lo+1, tmp(:), [hi-lo+1,1], @(x){unique(xyz(x,2:end),'rows')}, {zeros(0,size(xyz,2)-1)});
		minLen = minSz(dimI);
		maxLen = maxSz(dimI);
		for ii = 1:numel(vals)
			if dimI==1
				flbnProgress(ii-1,numel(vals))
			end
			first = vals(ii);
			for last = first:min(hi,first+maxLen-1)
				rangeCnt = rangeCnt + 1;
				nxt = slabIdx{last-lo+1};
				if isempty(nxt)
					break
				end
				if last==first
					slab = nxt;
				else
					slab = intersect(slab,nxt,'rows');
				end
				if isempty(slab)
					break
				end
				len = last - first + 1;
				if len<minLen
					continue
				end
				nxtMult = mult*len;
				if ceil(minHV/nxtMult)>floor(maxHV/nxtMult)
					continue
				end
				tempBox(2*dimI-[1,0]) = [first,last];
				flbnIndexRec(dimI+1,slab,nxtMult)
			end
		end
	end
%
	function flbn2D(dim2,msk2,mult,offset)
		% Tailored histogram/monotonic-stack terminal kernel.
		tmpr = any(msk2,2);
		tmpc = any(msk2,1);
		minr = find(tmpr,1,'first');
		minc = find(tmpc,1,'first');
		maxr = find(tmpr,1,'last');
		maxc = find(tmpc,1,'last');
		if isempty(minr) || isempty(minc)
			return
		end
		msk2 = logical(msk2(minr:maxr,minc:maxc));
		offset = offset + [minr-1,minc-1];
		[maxr,maxc] = size(msk2);
		minH = minSz(dim2);
		maxH = min(maxSz(dim2),maxr);
		minW = minSz(dim2+1);
		maxW = min(maxSz(dim2+1),maxc);
		minA = ceil(minHV/mult);
		maxA = floor(maxHV/mult);
		if minH>maxH || minW>maxW || minA>maxA
			return
		end
		heights  = zeros(1,maxc);
		stackPos = zeros(1,maxc+1);
		stackHgt = zeros(1,maxc+1);
		for rr = 1:maxr
			if dim2==1
				flbnProgress(rr-1,maxr)
			end
			rOne = msk2(rr,:);
			% Update cumulative heights
			heights = heights + 1;
			heights(~rOne) = 0;
			stackSize = 0;
			for cc = 1:maxc
				hh    = heights(cc);
				start = cc;
				while stackSize>0 && stackHgt(stackSize)>hh
					popH = stackHgt(stackSize);
					popC = stackPos(stackSize);
					popW = cc - popC;
					stackSize = stackSize - 1;
					flbn2DCandidate(popH,popC,popW,rr)
					start = popC;
				end
				if hh>0 && (stackSize==0 || stackHgt(stackSize)<hh)
					stackSize = stackSize + 1;
					stackPos(stackSize) = start;
					stackHgt(stackSize) = hh;
				end
			end
			% Process remaining elements in stack (end of row)
			cEnd = maxc + 1;
			while stackSize>0
				popH = stackHgt(stackSize);
				popC = stackPos(stackSize);
				popW = cEnd - popC;
				stackSize = stackSize - 1;
				flbn2DCandidate(popH,popC,popW,rr)
			end
		end
		%
		function flbn2DCandidate(popH,popC,popW,rr)
			% Evaluate one histogram rectangle and update the best candidates.
			Hmax = min(popH,maxH);
			Wmax = min(popW,maxW);
			if mult*Hmax*Wmax<hyperVol
				return % cannot match or beat the current best
			end
			Hmin = minH;
			if isinf(maxA) % only the tallest shape can be the largest
				Hmin = max(Hmin,Hmax);
			end
			effA = 0;
			for eH = Hmin:Hmax
				eW = min(Wmax,floor(maxA/eH));
				if eW>=minW && eH*eW>effA
					effA = eH*eW;
				end
			end
			if effA<minA || mult*effA<hyperVol
				return
			end
			for eH = Hmin:Hmax
				eW = min(Wmax,floor(maxA/eH));
				if eW<minW || eH*eW~=effA
					continue
				end
				for dR = 0:popH-eH
					r1c = rr - popH + 1 + dR + offset(1);
					for dC = 0:popW-eW
						c1c = popC + dC + offset(2);
						tempBox(2*dim2-[1,0]) = [r1c,r1c+eH-1];
						tempBox(2*(dim2+1)-[1,0]) = [c1c,c1c+eW-1];
						flbnKeep(mult*effA)
						if size(bIdx,1)>=maxN
							return % no space left for further ties
						end
					end
				end
			end
		end
	end
%
	function flbnKeep(candHV)
		% Keep the candidate if it is a new best, or if it ties and there is space.
		if candHV>hyperVol
			hyperVol = candHV;
			bIdx = tempBox;
			if wsvs==1
				fprintf('%s:  ranges=%d, best=%g\n',mfnm,rangeCnt,hyperVol)
			end
		elseif candHV==hyperVol && size(bIdx,1)<maxN
			if isempty(bIdx) || ~any(all(bIdx==repmat(tempBox,size(bIdx,1),1),2))
				bIdx(end+1,:) = tempBox;
			end
		end
	end
%
	function flbnProgress(nItr,tItr)
		% Display the current task number and the estimated time remaining.
		if abs(wsvs)==1
			tETR = flbnTimeText(toc(tic0)*(tItr-nItr)./nItr);
			tTmp = sprintf('%d of %d    ETR: %s', nItr+1, tItr, tETR);
			if wsvs>0
				fprintf('%s:  %s\n', mfnm, tTmp)
			end
			if wsvs<0
				waitbar(nItr./tItr, wBar, tTmp)
			end
		end
	end
%
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%findLargestBoxND
function flbnwbDelete(wb)
try %#ok<TRYNC>
	delete(wb)
end
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%flbnwbDelete
function out = flbnCheckIndex(ord,anm,inp)
assert(isnumeric(inp)&&isreal(inp)&&(isvector(inp)||isequal(inp,[])),...
	sprintf('SC:findLargestBoxND:%s:notRealNumericVector',anm),...
	'%s input <%s> must be a real numeric vector',ord,anm)
assert(all(isfinite(inp)),...
	sprintf('SC:findLargestBoxND:%s:nonfiniteValues',anm),...
	'%s input <%s> must not contain Inf/Nan values',ord,anm)
assert(isinteger(inp) || all(fix(inp)==inp),...
	sprintf('SC:findLargestBoxND:%s:fractionalValues',anm),...
	'%s input <%s> must not contain fractional values',ord,anm)
assert(all(inp>0),...
	sprintf('SC:findLargestBoxND:%s:nonpositiveValues',anm),...
	'%s input <%s> must not contain zero/negative values',ord,anm)
out = double(inp(:));
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%flbnCheckIndex
function ss = flbnGeometry(bIdx,bSize)
% Return basic geometry information about the provided hyperrectangle.
D = numel(bSize);
ss = struct('indices',bIdx, 'size',bSize); % 1x2D, 1xD
ss.corners = bIdx + repmat([-0.5,+0.5],1,D);
ss.center = (bIdx(1:2:end)+bIdx(2:2:end))./2;
ss.hyperVol = prod(bSize);
ss.hyperSurf = 2*sum(arrayfun(@(k)prod(bSize([1:k-1,k+1:end])),1:D));
ss.diagonal = sqrt(sum(bSize.^2));
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%flbnGeometry
function str = flbnTimeText(toa)
if ~isfinite(toa)
	str = 'TBD...';
	return
end
dpf = 1e2;
spl = [0,0,0,ceil(toa*dpf)./dpf]; % s.f
spl(3:4) = flbnFixRem(spl(4),60); % m:s
spl(2:3) = flbnFixRem(spl(3),60); % h:m
spl(1:2) = flbnFixRem(spl(2),24); % d:h
idx = spl~=0 | [false(1,3),~any(spl)];
spl(2,:) = 'dhms';
str = sprintf('%g%c',spl(:,idx));
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%flbnTimeText
function V = flbnFixRem(N,D)
V = [fix(N./D),rem(N,D)];
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%flbnFixRem
function stpo = flbnOptions(stpo,opts)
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
		error('SC:findLargestBoxND:options:UnknownOptionName',...
			'Unknown option: <%s>.\nOptions are:%s.',ofn,ont(2:end))
	elseif nnz(oix)>1
		dnt = sprintf(', <%s>',ofc{oix});
		error('SC:findLargestBoxND:options:DuplicateOptionNames',...
			'Duplicate option names:%s.',dnt(2:end))
	end
	arg = opts.(ofn);
	dfn = dfc{dix};
	switch dfn
		case {'maxHV','maxN'}
			flbnScalar(@le,8804)
		case 'minHV'
			flbnScalar(@lt,60)
		case 'maxSize'
			flbnVector(@le,8804)
		case 'minSize'
			flbnVector(@lt,60)
		case 'display'
			flbnString('silent','summary','verbose','waitbar')
		otherwise
			error('SC:findLargestBoxND:options:MissingCase','Please report this bug.')
	end
	stpo.(dfn) = arg;
end
%
%% Nested Functions %%
%
	function flbnString(varargin) % text.
		if ~(ischar(arg)&&ndims(arg)<3&&size(arg,1)==1&&any(strcmpi(arg,varargin))) %#ok<ISMAT>
			tmp = sprintf(', "%s"',varargin{:});
			error(sprintf('SC:findLargestBoxND:%s:UnknownValue',dfn),...
				'The <%s> value must be one of:%s.',dfn,tmp(2:end));
		end
		arg = lower(arg);
	end
	function flbnScalar(fnh,utf) % numeric
		assert(isnumeric(arg)&&isscalar(arg),...
			sprintf('SC:findLargestBoxND:%s:NotScalarNumeric',dfn),...
			'The <%s> value must be a scalar numeric.',dfn)
		assert(isreal(arg),...
			sprintf('SC:findLargestBoxND:%s:NotRealNumeric',dfn),...
			'The <%s> value cannot be complex. Input: %g%+gi',dfn,real(arg),imag(arg))
		assert(arg>0 && fnh(arg,Inf),...
			sprintf('SC:findLargestBoxND:%s:OutOfRange',dfn),...
			'The <%s> value must be 1\x2264%s%cInf. Input: %g',dfn,dfn,utf,arg)
		assert(fix(arg)==arg,...
			sprintf('SC:findLargestBoxND:%s:NotWholeNumeric',dfn),...
			'The <%s> value must be a whole number. Input: %g',dfn,arg)
		arg = double(arg);
	end
	function flbnVector(fnh,utf) % numeric
		assert(isnumeric(arg)&&isvector(arg),...
			sprintf('SC:findLargestBoxND:%s:NotVectorNumeric',dfn),...
			'The <%s> value must be a vector numeric.',dfn)
		assert(isreal(arg),...
			sprintf('SC:findLargestBoxND:%s:NotRealNumeric',dfn),...
			'The <%s> vector cannot be complex.',dfn)
		arg = arg(:);
		assert(all(arg>0) && all(fnh(arg,Inf)),...
			sprintf('SC:findLargestBoxND:%s:OutOfRange',dfn),...
			'The <%s> values must be 1\x2264%s%cInf.',dfn,dfn,utf)
		assert(all(fix(arg)==arg),...
			sprintf('SC:findLargestBoxND:%s:NotWholeNumeric',dfn),...
			'The <%s> values must be whole numbers.',dfn)
		arg = double(arg);
	end
%
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%flbnOptions
function out = flbnSizeOption(inp,nd,pad)
if isscalar(inp)
	out = repmat(inp,nd,1);
else
	out = inp(:);
	out(end+1:nd) = pad;
end
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%flbnSizeOption
function s = flbnOrdinal(n)
c = {'th','st','nd','rd'};
t = mod(n,10);
h = mod(n,100);
s = sprintf('%d%s',n,c{1+t*(t<4 & (h<11 | h>13))});
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%flbnOrdinal
function arr = flbnss2c(arr)
% If scalar string then extract the character vector, otherwise data is unchanged.
if isa(arr,'string') && isscalar(arr)
	arr = arr{1};
end
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%flbnss2c
% Copyright (c) 2026 Stephen Cobeldick
%
% Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the "Software"), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions:
%
% The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.
%
% THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%license