function findLargestBoxND_Test()
% Testcases for the function findLargestBoxND.
%
%% Dependencies %%
%
% * MATLAB R2009b or later.
% * findLargestBoxND.m and privateMatChk.m
%
% See also FINDLARGESTBOXND PRIVATEMATCHK
obj = privateMatChk(@findLargestBoxND);
mainfun(obj) % count
obj.start()
mainfun(obj) % check
obj.finish()
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%findLargestBoxND_Test
function mainfun(chk)
%
%% Fifth Output %%
% 
% Union hypervolume (5th output): four overlapping boxes cover all but the hole
M = true(5,5);
M(3,3) = false;
chk.i(M).o([1,2,1,5;1,5,1,2;1,5,4,5;4,5,1,5],[2,5;5,2;5,2;2,5],10,@i,24)
%
% Union volume (5th output): two overlapping 90-voxel slabs, union = 90+90-27
M = false(10,10,3);
M(:,4:6,:) = true;
M(4:6,:,:) = true;
chk.i(M,'maxN',2).o(@i,@i,90,@i,153)
%
%% Edge Cases %%
%
% Empty logical (0x0)
chk.i(false(0,0)).o([],[],0)
%
% Empty numeric (0x0)
chk.i([]).o([],[],0)
%
% Empty logical (0xN)
chk.i(false(0,5)).o([],[],0)
%
% Empty logical (Nx0)
chk.i(false(5,0)).o([],[],0)
%
% Empty logical (0x0x0)
chk.i(false(0,0,0)).o([],[],0)
%
% Empty logical (Nx0xN)
chk.i(false(5,0,5)).o([],[],0)
%
% Empty index vectors (2 inputs)
chk.i([],[]).o([],[],0)
%
% Empty index vectors (3 inputs)
chk.i([],[],[]).o([],[],0)
%
% All false (no valid elements)
chk.i(false(4,5)).o([],[],0)
%
% All false 3D
chk.i(false(4,5,6)).o([],[],0)
%
% Single element - false
chk.i(false(1,1)).o([],[],0)
%
% Single element - true
M = true(1,1);
chk.i(M).o([1,1,1,1],[1,1],1)
%
% All true (rows < columns)
M = true(4,5);
chk.i(M).o([1,4,1,5],[4,5],20)
%
% All true (rows > columns, dimensions are reordered internally)
M = true(5,4);
chk.i(M).o([1,5,1,4],[5,4],20)
%
% All true (square)
M = true(3,3);
chk.i(M).o([1,3,1,3],[3,3],9)
%
% Single true element in larger matrix
M = false(5,5);
M(3,3) = true;
chk.i(M).o([3,3,3,3],[1,1],1)
%
% Numeric mask: double
M = false(5,6);
M(2:4,3:6) = true;
chk.i(double(M)).o([2,4,3,6],[3,4],12)
%
% Numeric mask: uint8
M = false(5,6);
M(2:4,3:6) = true;
chk.i(uint8(M)).o([2,4,3,6],[3,4],12)
%
% Numeric mask: any non-zero value is usable
M = [0,2,-1;3,0.5,0];
chk.i(M).o([1,1,2,3;1,2,2,2;2,2,1,2],[1,2;2,1;1,2],2)
%
%% One-Row and One-Column Masks (these are 2D arrays) %%
%
% Single row - all true
M = true(1,7);
chk.i(M).o([1,1,1,7],[1,7],7)
%
% Single row - partial
M = [0,1,1,1,0,1,0];
chk.i(M).o([1,1,2,4],[1,3],3)
%
% Single row - alternating
M = [1,0,1,0,1,0,1];
chk.i(M).o([1,1,1,1;1,1,3,3;1,1,5,5;1,1,7,7],[1,1;1,1;1,1;1,1],1)
%
% Single column - all true
M = true(6,1);
chk.i(M).o([1,6,1,1],[6,1],6)
%
% Single column - partial
M = [0;1;1;1;0;1;0];
chk.i(M).o([2,4,1,1],[3,1],3)
%
% Single column - alternating
M = [1;0;1;0;1;0;1];
chk.i(M).o([1,1,1,1;3,3,1,1;5,5,1,1;7,7,1,1],[1,1;1,1;1,1;1,1],1)
%
% Row vector limited to length 4 (all windows of equal volume)
M = true(1,7);
chk.i(M,'maxSize',4,'maxHV',4).o([1,1,1,4;1,1,2,5;1,1,3,6;1,1,4,7],[1,4;1,4;1,4;1,4],4)
%
%% Simple 2D Shapes %%
%
% Rectangle in corner
M = false(8,10);
M(1:3,1:5) = true;
chk.i(M).o([1,3,1,5],[3,5],15)
%
% Rectangle in centre
M = false(10,12);
M(3:6,4:9) = true;
chk.i(M).o([3,6,4,9],[4,6],24)
%
% Wide rectangle
M = false(5,15);
M(2:4,3:13) = true;
chk.i(M).o([2,4,3,13],[3,11],33)
%
% Tall rectangle
M = false(15,5);
M(3:13,2:4) = true;
chk.i(M).o([3,13,2,4],[11,3],33)
%
% Two separate true elements (both returned)
M = false(5,5);
M(2,2) = true;
M(4,4) = true;
chk.i(M).o([2,2,2,2;4,4,4,4],[1,1;1,1],1)
%
% Four corners only
M = false(5,5);
M(1,1) = true;
M(1,5) = true;
M(5,1) = true;
M(5,5) = true;
chk.i(M).o([1,1,1,1;1,1,5,5;5,5,1,1;5,5,5,5],[1,1;1,1;1,1;1,1],1)
%
% Diagonal (each box has volume 1)
M = [1,0,0,0,0;0,1,0,0,0;0,0,1,0,0;0,0,0,1,0;0,0,0,0,1];
chk.i(M).o([1,1,1,1;2,2,2,2;3,3,3,3;4,4,4,4;5,5,5,5],[1,1;1,1;1,1;1,1;1,1],1)
%
% Large L-shape
M = false(10,10);
M(1:8,1:2) = true;
M(6:8,1:6) = true;
chk.i(M).o([6,8,1,6],[3,6],18)
%
% L-shape with equal arms
M = false(5,5);
M(1:3,1) = true;
M(3,1:3) = true;
chk.i(M).o([1,3,1,1;3,3,1,3],[3,1;1,3],3)
%
% T-shape
M = false(7,7);
M(1:2,2:6) = true;
M(1:5,3:5) = true;
chk.i(M).o([1,5,3,5],[5,3],15)
%
% Cross
M = false(9,9);
M(4:6,:) = true;
M(:,4:6) = true;
chk.i(M).o([4,6,1,9;1,9,4,6],[3,9;9,3],27)
%
% U-shape
M = false(7,7);
M(1:6,1:2) = true;
M(1:6,6:7) = true;
M(5:6,1:7) = true;
chk.i(M).o([5,6,1,7],[2,7],14)
%
% Donut
M = true(8,10);
M(3:6,3:8) = false;
chk.i(M).o([1,2,1,10;7,8,1,10],[2,10;2,10],20)
%
% Dense matrix with single hole
M = true(5,5);
M(3,3) = false;
chk.i(M).o([1,2,1,5;1,5,1,2;1,5,4,5;4,5,1,5],[2,5;5,2;5,2;2,5],10)
%
% Grid
M = true(10,10);
M(5,:) = false;
M(:,5) = false;
chk.i(M).o([6,10,6,10],[5,5],25)
%
% Rectangle touching all edges
M = false(6,8);
M(1,:) = true;
M(6,:) = true;
M(:,1) = true;
M(:,8) = true;
chk.i(M).o([1,1,1,8;6,6,1,8],[1,8;1,8],8)
%
% Overlapping rectangles
M = false(8,10);
M(2:5,2:6) = true;
M(4:7,5:9) = true;
chk.i(M).o([2,5,2,6;4,7,5,9],[4,5;4,5],20)
%
% Rectangle in each corner
M = false(10,10);
M(1:2,1:2) = true;
M(1:2,9:10) = true;
M(9:10,1:2) = true;
M(9:10,9:10) = true;
chk.i(M).o([1,2,1,2;1,2,9,10;9,10,1,2;9,10,9,10],[2,2;2,2;2,2;2,2],4)
%
% Very wide
M = false(2,99);
M(1,10:40) = true;
chk.i(M).o([1,1,10,40],[1,31],31)
%
% Very tall
M = false(99,2);
M(10:40,1) = true;
chk.i(M).o([10,40,1,1],[31,1],31)
%
% LeetCode 85
M = [1,0,1,0,0;1,0,1,1,1;1,1,1,1,1;1,0,0,1,0];
chk.i(M).o([2,3,3,5],[2,3],6)
%
% GeeksforGeeks
M = [0,1,1,0;1,1,1,1;1,1,1,1;1,1,0,0];
chk.i(M).o([2,3,1,4],[2,4],8)
%
% InterviewBit
M = [1,1,1;0,1,1;1,0,0];
chk.i(M).o([1,2,2,3],[2,2],4)
%
% Anti-diagonal pair
M = [0,1;1,0];
chk.i(M).o([1,1,2,2;2,2,1,1],[1,1;1,1],1)
%
% Histogram: mountain
M = [0,0,1,0,0;0,1,1,1,0;1,1,1,1,1];
chk.i(M).o([2,3,2,4],[2,3],6)
%
% Histogram: valley
M = [1,1,1,1,1;0,1,1,1,0;0,0,1,0,0];
chk.i(M).o([1,2,2,4],[2,3],6)
%
% Histogram: increasing
M = false(6,6);
for k = 1:6
	M(7-k:6,k) = true;
end
chk.i(M).o([3,6,4,6;4,6,3,6],[4,3;3,4],12)
%
% Histogram: decreasing
M = false(6,6);
for k = 1:6
	M(1:k,k) = true;
end
chk.i(M).o([1,3,3,6;1,4,4,6],[3,4;4,3],12)
%
% Ascending staircase
M = [1,1,1,0,0;0,1,1,1,0;0,0,1,1,1;0,0,0,1,1];
chk.i(M).o([1,2,2,3;2,3,3,4;3,4,4,5],[2,2;2,2;2,2],4)
%
% Descending staircase
M = [0,0,0,1,1;0,0,1,1,1;0,1,1,1,0;1,1,1,0,0];
chk.i(M).o([1,2,4,5;2,3,3,4;3,4,2,3],[2,2;2,2;2,2],4)
%
% Checkerboard
M = [1,0,1,0;0,1,0,1;1,0,1,0;0,1,0,1];
chk.i(M).o([1,1,1,1;1,1,3,3;2,2,2,2;2,2,4,4;3,3,1,1;3,3,3,3;4,4,2,2;4,4,4,4],[1,1;1,1;1,1;1,1;1,1;1,1;1,1;1,1],1)
%
% Vertical stripes
M = [1,0,1,0,1,0;1,0,1,0,1,0;1,0,1,0,1,0;1,0,1,0,1,0;1,0,1,0,1,0];
chk.i(M).o([1,5,1,1;1,5,3,3;1,5,5,5],[5,1;5,1;5,1],5)
%
% Horizontal stripes
M = [1,1,1,1,1,1,1,1;0,0,0,0,0,0,0,0;1,1,1,1,1,1,1,1;0,0,0,0,0,0,0,0;1,1,1,1,1,1,1,1;0,0,0,0,0,0,0,0];
chk.i(M).o([1,1,1,8;3,3,1,8;5,5,1,8],[1,8;1,8;1,8],8)
%
% Dense matrix with diagonal hole
M = [0,1,1,1,1,1,1,1;1,0,1,1,1,1,1,1;1,1,0,1,1,1,1,1;1,1,1,0,1,1,1,1;1,1,1,1,0,1,1,1;1,1,1,1,1,0,1,1;1,1,1,1,1,1,0,1;1,1,1,1,1,1,1,0];
chk.i(M).o([1,4,5,8;5,8,1,4],[4,4;4,4],16)
%
% Double nested rectangles
M = true(11,11);
M(3:9,3:9) = false;
M(5:7,5:7) = true;
chk.i(M).o([1,2,1,11;1,11,1,2;1,11,10,11;10,11,1,11],[2,11;11,2;11,2;2,11],22)
%
%% Three, Four, and Five Dimensions %%
%
% 3D all true (smallest dimension first)
M = true(4,5,6);
chk.i(M).o([1,4,1,5,1,6],[4,5,6],120)
%
% 3D all true (smallest dimension last)
M = true(6,5,4);
chk.i(M).o([1,6,1,5,1,4],[6,5,4],120)
%
% 3D all true (smallest dimension in the middle)
M = true(6,4,5);
chk.i(M).o([1,6,1,4,1,5],[6,4,5],120)
%
% 3D all true (cube)
M = true(3,3,3);
chk.i(M).o([1,3,1,3,1,3],[3,3,3],27)
%
% 3D sheet 1xNxN
M = true(1,5,8);
chk.i(M).o([1,1,1,5,1,8],[1,5,8],40)
%
% 3D sheet Nx1xN
M = true(6,1,8);
chk.i(M).o([1,6,1,1,1,8],[6,1,8],48)
%
% 3D rod 1x1xN
M = true(1,1,10);
chk.i(M).o([1,1,1,1,1,10],[1,1,10],10)
%
% 3D single element
M = true(1,1,1);
chk.i(M).o([1,1,1,1],[1,1],1)
%
% 3D single true voxel
M = false(5,5,5);
M(3,3,3) = true;
chk.i(M).o([3,3,3,3,3,3],[1,1,1],1)
%
% Documentation example
M = false(9,9,9);
M(2:3,2:5,2:4) = true;
M(3:5,3:7,3:6) = true;
chk.i(M).o([3,5,3,7,3,6],[3,5,4],60)
%
% Three boxes of different volumes
M = false(12,12,12);
M(1:2,1:3,1:2) = true;
M(5:7,5:9,5:8) = true;
M(9:10,9:11,9:11) = true;
chk.i(M).o([5,7,5,9,5,8],[3,5,4],60)
%
% Box with all three dimensions different, small dimension first
M = false(5,6,7);
M(2:4,2:5,3:6) = true;
chk.i(M).o([2,4,2,5,3,6],[3,4,4],48)
%
% Box with all three dimensions different, small dimension last
M = false(7,6,5);
M(3:6,2:5,2:4) = true;
chk.i(M).o([3,6,2,5,2,4],[4,4,3],48)
%
% Box with all three dimensions different, small dimension in the middle
M = false(7,5,6);
M(3:6,2:4,2:5) = true;
chk.i(M).o([3,6,2,4,2,5],[4,3,4],48)
%
% 3D: single false voxel in an all-true array
M = true(5,5,5);
M(3,3,3) = false;
chk.i(M,'maxN',1).o([1,2,1,5,1,5],[2,5,5],50)
%
% 3D: L-shaped region
M = false(10,10,5);
M(2:8,2:4,1:5) = true;
M(2:4,2:8,1:5) = true;
chk.i(M,'maxN',1).o([2,4,2,8,1,5],[3,7,5],105)
%
% 3D: cross pattern
M = false(10,10,3);
M(:,4:6,:) = true;
M(4:6,:,:) = true;
chk.i(M,'maxN',1).o([4,6,1,10,1,3],[3,10,3],90)
%
% 3D: hollow cube shell
M = true(8,8,8);
M(2:7,2:7,2:7) = false;
chk.i(M,'maxN',1).o([1,1,1,8,1,8],[1,8,8],64)
%
% 3D: one page removed
M = true(9,9,9);
M(:,:,5) = false;
chk.i(M,'maxN',1).o([1,9,1,9,1,4],[9,9,4],324)
%
% 3D: one row plane removed
M = true(8,8,8);
M(4,:,:) = false;
chk.i(M,'maxN',1).o([5,8,1,8,1,8],[4,8,8],256)
%
% LeetCode 85 repeated through 5 pages
M2D = logical([1,0,1,0,0; 1,0,1,1,1; 1,1,1,1,1; 1,0,0,1,0]);
M = repmat(M2D,[1,1,5]);
chk.i(M,'maxN',1).o([2,3,3,5,1,5],[2,3,5],30)
%
% 4D box
M = false(5,6,4,3);
M(2:4,2:5,1:3,2:3) = true;
chk.i(M).o([2,4,2,5,1,3,2,3],[3,4,3,2],72)
%
% 4D box (equal dimension sizes)
M = false(5,5,5,5);
M(2:4,2:3,2:5,1:3) = true;
chk.i(M).o([2,4,2,3,2,5,1,3],[3,2,4,3],72)
%
% 5D box
M = false(3,4,3,2,2);
M(1:2,2:4,1:3,1:2,2) = true;
chk.i(M).o([1,2,2,4,1,3,1,2,2,2],[2,3,3,2,1],36)
%
% 4D all true
M = true(2,3,2,3);
chk.i(M).o([1,2,1,3,1,2,1,3],[2,3,2,3],36)
%
%% Multiple Equal Maxima and maxN %%
%
% Two equal boxes (all returned by default)
M = false(2,10);
M(:,1:4) = true;
M(:,7:10) = true;
chk.i(M).o([1,2,1,4;1,2,7,10],[2,4;2,4],8)
%
% maxN=1 returns only the first box
M = false(2,10);
M(:,1:4) = true;
M(:,7:10) = true;
chk.i(M,'maxN',1).o([1,2,1,4],[2,4],8)
%
% maxN=2 returns both boxes
M = false(2,10);
M(:,1:4) = true;
M(:,7:10) = true;
chk.i(M,'maxN',2).o([1,2,1,4;1,2,7,10],[2,4;2,4],8)
%
% maxN larger than the number of boxes
M = false(2,10);
M(:,1:4) = true;
M(:,7:10) = true;
chk.i(M,'maxN',5).o([1,2,1,4;1,2,7,10],[2,4;2,4],8)
%
% Equal boxes arranged vertically (dimensions reordered)
M = false(10,2);
M(1:4,:) = true;
M(7:10,:) = true;
chk.i(M).o([1,4,1,2;7,10,1,2],[4,2;4,2],8)
%
% Filling maxN early must not block a later larger box
M = false(4,12);
M(1,1) = true;
M(1,3) = true;
M(2:4,8:12) = true;
chk.i(M,'maxN',2).o([2,4,8,12],[3,5],15)
%
% 3D: two equal boxes
M = false(8,8,5);
M(1:2,1:3,1:2) = true;
M(5:6,5:7,3:4) = true;
chk.i(M,'maxN',1).o([1,2,1,3,1,2],[2,3,2],12)
%
% 3D: two equal boxes, maxN=2
M = false(8,8,5);
M(1:2,1:3,1:2) = true;
M(5:6,5:7,3:4) = true;
chk.i(M,'maxN',2).o([1,2,1,3,1,2;5,6,5,7,3,4],[2,3,2;2,3,2],12)
%
% 3D: two equal cubes
M = false(10,10,10);
M(1:3,1:3,1:3) = true;
M(7:9,7:9,7:9) = true;
chk.i(M).o([1,3,1,3,1,3;7,9,7,9,7,9],[3,3,3;3,3,3],27)
%
%% Size and Hypervolume Options %%
%
% minHV equal to the volume
M = false(7,7);
M(2:6,2:5) = true;
chk.i(M,'minHV',20).o([2,6,2,5],[5,4],20)
%
% minHV above the volume
M = false(7,7);
M(2:6,2:5) = true;
chk.i(M,'minHV',21).o([],[],0)
%
% maxHV equal to the volume
M = false(7,7);
M(2:6,2:5) = true;
chk.i(M,'maxHV',20).o([2,6,2,5],[5,4],20)
%
% maxHV below the volume: best shape 4x4
M = false(7,7);
M(2:6,2:5) = true;
chk.i(M,'maxHV',19,'maxN',1).o([2,5,2,5],[4,4],16)
%
% maxHV=15
M = false(7,7);
M(2:6,2:5) = true;
chk.i(M,'maxHV',15,'maxN',1).o([2,6,2,4],[5,3],15)
%
% maxHV=12
M = false(7,7);
M(2:6,2:5) = true;
chk.i(M,'maxHV',12,'maxN',1).o([2,4,2,5],[3,4],12)
%
% maxHV=12 (all boxes)
M = false(7,7);
M(2:6,2:5) = true;
chk.i(M,'maxHV',12).o([2,4,2,5;3,5,2,5;2,5,2,4;2,5,3,5;4,6,2,5;3,6,2,4;3,6,3,5],[3,4;3,4;4,3;4,3;3,4;4,3;4,3],12)
%
% minHV+maxHV range
M = false(7,7);
M(2:6,2:5) = true;
chk.i(M,'minHV',12,'maxHV',15,'maxN',1).o([2,6,2,4],[5,3],15)
%
% minSize at the block size
M = false(7,7);
M(2:6,2:5) = true;
chk.i(M,'minSize',[5,4]).o([2,6,2,5],[5,4],20)
%
% minSize above the block size
M = false(7,7);
M(2:6,2:5) = true;
chk.i(M,'minSize',[5,5]).o([],[],0)
%
% minSize above the array size
M = false(7,7);
M(2:6,2:5) = true;
chk.i(M,'minSize',8).o([],[],0)
%
% maxSize scalar applies to every dimension
M = false(7,7);
M(2:6,2:5) = true;
chk.i(M,'maxSize',3,'maxN',1).o([2,4,2,4],[3,3],9)
%
% maxSize vector
M = false(7,7);
M(2:6,2:5) = true;
chk.i(M,'maxSize',[3,Inf],'maxN',1).o([2,4,2,5],[3,4],12)
%
% maxSize vector, second dimension
M = false(7,7);
M(2:6,2:5) = true;
chk.i(M,'maxSize',[Inf,2],'maxN',1).o([2,6,2,3],[5,2],10)
%
% minSize+maxSize range
M = false(7,7);
M(2:6,2:5) = true;
chk.i(M,'minSize',[3,2],'maxSize',[4,3],'maxN',1).o([2,5,2,4],[4,3],12)
%
% maxSize 2 on 3x3: every 2x2 box
M = true(3,3);
chk.i(M,'maxSize',2).o([1,2,1,2;1,2,2,3;2,3,1,2;2,3,2,3],[2,2;2,2;2,2;2,2],4)
%
% maxSize 2 on 3x3x3: every 2x2x2 box
M = true(3,3,3);
chk.i(M,'maxSize',2).o([1,2,1,2,1,2;1,2,1,2,2,3;1,2,2,3,1,2;1,2,2,3,2,3;2,3,1,2,1,2;2,3,1,2,2,3;2,3,2,3,1,2;2,3,2,3,2,3],[2,2,2;2,2,2;2,2,2;2,2,2;2,2,2;2,2,2;2,2,2;2,2,2],8)
%
% maxSize 2 on a non-square array (dimensions reordered)
M = true(4,3);
chk.i(M,'maxSize',2).o([1,2,1,2;2,3,1,2;3,4,1,2;1,2,2,3;2,3,2,3;3,4,2,3],[2,2;2,2;2,2;2,2;2,2;2,2],4)
%
% 3D block: minSize at block size
M = false(10,10,5);
M(2:5,3:7,2:4) = true;
chk.i(M,'minSize',[4,5,3]).o([2,5,3,7,2,4],[4,5,3],60)
%
% 3D block: minSize above depth
M = false(10,10,5);
M(2:5,3:7,2:4) = true;
chk.i(M,'minSize',[1,1,4]).o([],[],0)
%
% 3D block: maxSize height 3
M = false(10,10,5);
M(2:5,3:7,2:4) = true;
chk.i(M,'maxSize',[3,Inf,Inf],'maxN',1).o([2,4,3,7,2,4],[3,5,3],45)
%
% 3D block: maxSize width 4
M = false(10,10,5);
M(2:5,3:7,2:4) = true;
chk.i(M,'maxSize',[Inf,4,Inf],'maxN',1).o([2,5,3,6,2,4],[4,4,3],48)
%
% 3D block: maxSize depth 2
M = false(10,10,5);
M(2:5,3:7,2:4) = true;
chk.i(M,'maxSize',[Inf,Inf,2],'maxN',1).o([2,5,3,7,2,3],[4,5,2],40)
%
% 3D block: maxSize depth 1
M = false(10,10,5);
M(2:5,3:7,2:4) = true;
chk.i(M,'maxSize',[Inf,Inf,1],'maxN',1).o([2,5,3,7,2,2],[4,5,1],20)
%
% 3D block: maxSize height 3 and depth 2
M = false(10,10,5);
M(2:5,3:7,2:4) = true;
chk.i(M,'maxSize',[3,Inf,2],'maxN',1).o([2,4,3,7,2,3],[3,5,2],30)
%
% 3D block: maxHV=59
M = false(10,10,5);
M(2:5,3:7,2:4) = true;
chk.i(M,'maxHV',59,'maxN',1).o([2,5,3,6,2,4],[4,4,3],48)
%
% 3D block: maxHV=20
M = false(10,10,5);
M(2:5,3:7,2:4) = true;
chk.i(M,'maxHV',20,'maxN',1).o([2,5,3,7,2,2],[4,5,1],20)
%
% 3D block: minHV=61
M = false(10,10,5);
M(2:5,3:7,2:4) = true;
chk.i(M,'minHV',61).o([],[],0)
%
% 3D block: minHV+maxHV range
M = false(10,10,5);
M(2:5,3:7,2:4) = true;
chk.i(M,'minHV',45,'maxHV',60,'maxN',1).o([2,5,3,7,2,4],[4,5,3],60)
%
% 3D all true: maxSize [INF,3]
M = true(4,5,3);
chk.i(M,'maxSize',[Inf,3],'maxN',1).o([1,4,1,3,1,3],[4,3,3],36)
%
% 3D all true: minSize [2,2] with maxSize [INF,INF,2]
M = true(4,5,3);
chk.i(M,'minSize',[2,2],'maxSize',[Inf,Inf,2],'maxN',1).o([1,4,1,5,1,2],[4,5,2],40)
%
% 3D all true: maxHV=30
M = true(4,5,3);
chk.i(M,'maxHV',30,'maxN',1).o([1,3,1,5,1,2],[3,5,2],30)
%
% 3D all true: minSize above array size
M = true(4,5,3);
chk.i(M,'minSize',5).o([],[],0)
%
% 3D all true: minHV above total
M = true(4,5,3);
chk.i(M,'minHV',61).o([],[],0)
%
%% Trailing Singleton Dimensions %%
%
% 2D array with 4D size options
M = true(2,3);
chk.i(M,'minSize',[1,1,1,1],'maxSize',[Inf,Inf,1,1]).o([1,2,1,3,1,1,1,1],[2,3,1,1],6)
%
% 2D array with a size option for a third dimension
M = true(2,3);
chk.i(M,'maxSize',[Inf,Inf,1]).o([1,2,1,3,1,1],[2,3,1],6)
%
% minSize third dimension 2 exceeds the array
M = true(2,3);
chk.i(M,'minSize',[1,1,2]).o([],[],0)
%
%% Option Syntax %%
%
% Options in a scalar structure
M = true(5,6);
opts = struct('maxSize',[3,Inf],'maxHV',10,'maxN',1);
chk.i(M,opts).o([1,2,1,5],[2,5],10)
%
% Options in a scalar structure (3D)
M = false(10,10,5);
M(2:5,3:7,2:4) = true;
opts = struct('maxSize',[3,Inf,Inf],'maxN',1);
chk.i(M,opts).o([2,4,3,7,2,4],[3,5,3],45)
%
% Option names are case-insensitive (name-value)
M = true(2,3);
chk.i(M,'MAXN',1,'MaxSize',2).o([1,2,1,2],[2,2],4)
%
% Option names are case-insensitive (structure)
M = true(2,3);
opts = struct('MaxN',1,'MINHV',2);
chk.i(M,opts).o([1,2,1,3],[2,3],6)
%
% Display option is case-insensitive
chk.i(true(2,3),'display','SILENT').o([1,2,1,3],[2,3],6)
%
%% Index-Vector Inputs %%
%
% 2D indices
M = false(5,7);
M(2:4,2:5) = true;
[x1,x2] = ind2sub(size(M),find(M));
chk.i(x1,x2).o([2,4,2,5],[3,4],12)
%
% 2D single element
M = false(5,5);
M(3,3) = true;
[x1,x2] = ind2sub(size(M),find(M));
chk.i(x1,x2).o([3,3,3,3],[1,1],1)
%
% 2D large block
M = false(20,20);
M(5:15,7:17) = true;
[x1,x2] = ind2sub(size(M),find(M));
chk.i(x1,x2).o([5,15,7,17],[11,11],121)
%
% 2D disjoint blocks
M = false(12,12);
M(2:4,2:5) = true;
M(7:10,8:11) = true;
[x1,x2] = ind2sub(size(M),find(M));
chk.i(x1,x2).o([7,10,8,11],[4,4],16)
%
% 2D equal blocks (all returned)
M = false(2,10);
M(:,1:4) = true;
M(:,7:10) = true;
[x1,x2] = ind2sub(size(M),find(M));
chk.i(x1,x2).o([1,2,1,4;1,2,7,10],[2,4;2,4],8)
%
% 2D equal blocks, maxN=1
M = false(2,10);
M(:,1:4) = true;
M(:,7:10) = true;
[x1,x2] = ind2sub(size(M),find(M));
chk.i(x1,x2,'maxN',1).o([1,2,1,4],[2,4],8)
%
% 2D checkerboard
M = [1,0,1,0;0,1,0,1;1,0,1,0;0,1,0,1];
[x1,x2] = ind2sub(size(M),find(M));
chk.i(x1,x2).o([1,1,1,1;1,1,3,3;2,2,2,2;2,2,4,4;3,3,1,1;3,3,3,3;4,4,2,2;4,4,4,4],[1,1;1,1;1,1;1,1;1,1;1,1;1,1;1,1],1)
%
% 3D indices
M = false(9,9,9);
M(2:3,2:5,2:4) = true;
M(3:5,3:7,3:6) = true;
[x1,x2,x3] = ind2sub(size(M),find(M));
chk.i(x1,x2,x3).o([3,5,3,7,3,6],[3,5,4],60)
%
% 3D indices, small dimension last
M = false(7,6,5);
M(3:6,2:5,2:4) = true;
[x1,x2,x3] = ind2sub(size(M),find(M));
chk.i(x1,x2,x3).o([3,6,2,5,2,4],[4,4,3],48)
%
% 3D single voxel
M = false(5,5,5);
M(3,3,3) = true;
[x1,x2,x3] = ind2sub(size(M),find(M));
chk.i(x1,x2,x3).o([3,3,3,3,3,3],[1,1,1],1)
%
% 3D two cubes, maxN=1
M = false(10,10,10);
M(1:3,1:3,1:3) = true;
M(7:9,7:9,7:9) = true;
[x1,x2,x3] = ind2sub(size(M),find(M));
chk.i(x1,x2,x3,'maxN',1).o([1,3,1,3,1,3],[3,3,3],27)
%
% 3D indices with options
M = false(4,5,3);
M(2:4,2:5,2:3) = true;
[x1,x2,x3] = ind2sub(size(M),find(M));
chk.i(x1,x2,x3,'maxSize',[2,Inf],'maxN',1).o([2,3,2,5,2,3],[2,4,2],16)
%
% 3D indices with a gap in the first dimension
M = false(8,4,3);
M(1:2,1:4,1:3) = true;
M(5:8,1:3,1:3) = true;
[x1,x2,x3] = ind2sub(size(M),find(M));
chk.i(x1,x2,x3).o([5,8,1,3,1,3],[4,3,3],36)
%
% 4D indices
M = false(5,6,4,3);
M(2:4,2:5,1:3,2:3) = true;
[x1,x2,x3,x4] = ind2sub(size(M),find(M));
chk.i(x1,x2,x3,x4).o([2,4,2,5,1,3,2,3],[3,4,3,2],72)
%
% 5D indices
M = false(3,4,3,2,2);
M(1:2,2:4,1:3,1:2,2) = true;
[x1,x2,x3,x4,x5] = ind2sub(size(M),find(M));
chk.i(x1,x2,x3,x4,x5).o([1,2,2,4,1,3,1,2,2,2],[2,3,3,2,1],36)
%
% 2D indices with 4D size options
M = true(2,3);
[x1,x2] = ind2sub(size(M),find(M));
chk.i(x1,x2,'minSize',[1,1,1,1],'maxSize',[Inf,Inf,1,1]).o([1,2,1,3,1,1,1,1],[2,3,1,1],6)
%
% Indices: duplicates and unsorted order
x1 = [3;1;2;2;1;3;1];
x2 = [2;1;1;2;2;1;1];
chk.i(x1,x2).o([1,3,1,2],[3,2],6)
%
% Indices: integer-class vectors
chk.i(int32([1;2;3]),int32([1;1;1])).o([1,3,1,1],[3,1],3)
%
% Indices: row and column vectors are both accepted
chk.i(1:3,(1:3).').o([1,1,1,1;2,2,2,2;3,3,3,3],[1,1;1,1;1,1],1)
%
%% Error Handling %%
%
% Invalid mask data.
chk.i({true}).e('SC:findLargestBoxND:mask:invalidType')
chk.i('abc').e('SC:findLargestBoxND:mask:invalidType')
chk.i(1+1i).e('SC:findLargestBoxND:mask:complexData')
chk.i([1,NaN]).e('SC:findLargestBoxND:mask:nonfiniteData')
chk.i([1,Inf]).e('SC:findLargestBoxND:mask:nonfiniteData')
chk.i(cat(3,1,NaN)).e('SC:findLargestBoxND:mask:nonfiniteData')
%
% Index vectors must be real numeric vectors.
chk.i({1},1).e('SC:findLargestBoxND:idx1:notRealNumericVector')
chk.i(1,{1}).e('SC:findLargestBoxND:idx2:notRealNumericVector')
chk.i(1,1,{1}).e('SC:findLargestBoxND:idx3:notRealNumericVector')
chk.i(1,1,1,{1}).e('SC:findLargestBoxND:idx4:notRealNumericVector')
chk.i([1,2;3,4],1:4).e('SC:findLargestBoxND:idx1:notRealNumericVector')
chk.i(1:4,[1,2;3,4]).e('SC:findLargestBoxND:idx2:notRealNumericVector')
chk.i(1+1i,1).e('SC:findLargestBoxND:idx1:notRealNumericVector')
chk.i(1,1+1i).e('SC:findLargestBoxND:idx2:notRealNumericVector')
chk.i(true(2),1).e('SC:findLargestBoxND:idx1:notRealNumericVector')
%
% Index vectors must contain finite whole positive values.
chk.i([1,NaN],1:2).e('SC:findLargestBoxND:idx1:nonfiniteValues')
chk.i(1:2,[1,Inf]).e('SC:findLargestBoxND:idx2:nonfiniteValues')
chk.i(1:2,1:2,[1,NaN]).e('SC:findLargestBoxND:idx3:nonfiniteValues')
chk.i([1,2.5],1:2).e('SC:findLargestBoxND:idx1:fractionalValues')
chk.i(1:2,[1,2.5]).e('SC:findLargestBoxND:idx2:fractionalValues')
chk.i(1:2,1:2,[1,2.5]).e('SC:findLargestBoxND:idx3:fractionalValues')
chk.i([0,1],1:2).e('SC:findLargestBoxND:idx1:nonpositiveValues')
chk.i(1:2,[-1,1]).e('SC:findLargestBoxND:idx2:nonpositiveValues')
chk.i(1:2,1:2,[0,1]).e('SC:findLargestBoxND:idx3:nonpositiveValues')
%
% Index vectors must have equal lengths.
chk.i(1:2,1:3).e('SC:findLargestBoxND:indices:differentLengths')
chk.i([1;2],[1;2;3]).e('SC:findLargestBoxND:indices:differentLengths')
chk.i(1:2,1:2,1:3).e('SC:findLargestBoxND:indices:differentLengths')
%
% Unknown and duplicated option names.
chk.i(true(2),'unknownOption',1).e('SC:findLargestBoxND:options:UnknownOptionName')
chk.i(true(2),'maxHyperVol',4).e('SC:findLargestBoxND:options:UnknownOptionName')
chk.i(1:2,1:2,'unknownOption',1).e('SC:findLargestBoxND:options:UnknownOptionName')
%
opts = struct('maxN',1,'MAXN',2);
chk.i(true(2),opts).e('SC:findLargestBoxND:options:DuplicateOptionNames')
%
% Invalid display option.
chk.i(true(2),'display','loud').e('SC:findLargestBoxND:display:UnknownValue')
chk.i(true(2),'display',1).e('SC:findLargestBoxND:display:UnknownValue')
%
% Scalar numeric options must be scalar numeric values.
chk.i(true(2),'maxN',[1,2]).e('SC:findLargestBoxND:maxN:NotScalarNumeric')
chk.i(true(2),'minHV','one').e('SC:findLargestBoxND:minHV:NotScalarNumeric')
chk.i(true(2),'maxHV',{1}).e('SC:findLargestBoxND:maxHV:NotScalarNumeric')
%
% Scalar numeric options must be real.
chk.i(true(2),'maxHV',1+1i).e('SC:findLargestBoxND:maxHV:NotRealNumeric')
chk.i(true(2),'minHV',2+1i).e('SC:findLargestBoxND:minHV:NotRealNumeric')
%
% Scalar numeric options must be within their permitted ranges.
chk.i(true(2),'maxN',0).e('SC:findLargestBoxND:maxN:OutOfRange')
chk.i(true(2),'maxN',-1).e('SC:findLargestBoxND:maxN:OutOfRange')
chk.i(true(2),'maxHV',NaN).e('SC:findLargestBoxND:maxHV:OutOfRange')
chk.i(true(2),'minHV',Inf).e('SC:findLargestBoxND:minHV:OutOfRange')
chk.i(true(2),'minHV',0).e('SC:findLargestBoxND:minHV:OutOfRange')
%
% Scalar numeric options must be whole numbers.
chk.i(true(2),'maxN',2.5).e('SC:findLargestBoxND:maxN:NotWholeNumeric')
chk.i(true(2),'minHV',1.5).e('SC:findLargestBoxND:minHV:NotWholeNumeric')
chk.i(true(2),'maxHV',2.5).e('SC:findLargestBoxND:maxHV:NotWholeNumeric')
%
% Size options must be numeric vectors.
chk.i(true(2),'minSize','a').e('SC:findLargestBoxND:minSize:NotVectorNumeric')
chk.i(true(2),'maxSize',ones(2,2)).e('SC:findLargestBoxND:maxSize:NotVectorNumeric')
chk.i(true(2),'maxSize',{2}).e('SC:findLargestBoxND:maxSize:NotVectorNumeric')
%
% Size options must be real.
chk.i(true(2),'minSize',[1+1i,1]).e('SC:findLargestBoxND:minSize:NotRealNumeric')
chk.i(true(2),'maxSize',[2,2+1i]).e('SC:findLargestBoxND:maxSize:NotRealNumeric')
%
% Size options must be within their permitted ranges.
chk.i(true(2),'minSize',[0,1]).e('SC:findLargestBoxND:minSize:OutOfRange')
chk.i(true(2),'minSize',Inf).e('SC:findLargestBoxND:minSize:OutOfRange')
chk.i(true(2),'maxSize',[2,0]).e('SC:findLargestBoxND:maxSize:OutOfRange')
chk.i(true(2),'maxSize',NaN).e('SC:findLargestBoxND:maxSize:OutOfRange')
%
% Size options must be whole numbers.
chk.i(true(2),'minSize',[1,1.5]).e('SC:findLargestBoxND:minSize:NotWholeNumeric')
chk.i(true(2),'maxSize',[2,1.5]).e('SC:findLargestBoxND:maxSize:NotWholeNumeric')
%
% Minimum values must not exceed corresponding maximum values.
chk.i(true(2),'minHV',3,'maxHV',2).e('SC:findLargestBoxND:options:InvertedHyperVolValues')
chk.i(true(2),'minSize',[3,1],'maxSize',[2,Inf]).e('SC:findLargestBoxND:options:InvertedSizeValues')
chk.i(true(2),'minSize',3,'maxSize',2).e('SC:findLargestBoxND:options:InvertedSizeValues')
chk.i(true(2),'minSize',[1,1,3],'maxSize',[Inf,Inf,2]).e('SC:findLargestBoxND:options:InvertedSizeValues')
%
% Size bounds must be compatible with hypervolume bounds.
chk.i(true(2),'minSize',[3,4],'maxHV',11).e('SC:findLargestBoxND:options:MinSizeExceedsMaxHV')
chk.i(true(2,2,2),'minSize',[2,3,4],'maxHV',23).e('SC:findLargestBoxND:options:MinSizeExceedsMaxHV')
chk.i(true(2),'maxSize',[2,3],'minHV',7).e('SC:findLargestBoxND:options:MaxSizeBelowMinHV')
chk.i(true(2,2,2),'maxSize',[2,3,4],'minHV',25).e('SC:findLargestBoxND:options:MaxSizeBelowMinHV')
%
end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%mainfun
% Copyright (c) 2026 Stephen Cobeldick
%
% Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the "Software"), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions:
%
% The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.
%
% THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%license