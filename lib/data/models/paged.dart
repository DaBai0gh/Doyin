/// 分页结果
class PageResult<T> {
  final List<T> items;
  final String? cursor;
  final bool hasMore;

  const PageResult({required this.items, this.cursor, this.hasMore = false});

  const PageResult.empty()
      : items = const [],
        cursor = null,
        hasMore = false;
}
