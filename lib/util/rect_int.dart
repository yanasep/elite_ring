
// int型で矩形を扱うためのクラス
class RectInt {
  final int left;
  final int top;
  final int right;
  final int bottom;

  RectInt(this.left, this.top, this.right, this.bottom);

  int get width => right - left;
  int get height => bottom - top;
}