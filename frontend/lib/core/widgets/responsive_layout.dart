import 'package:flutter/material.dart';

/// Memisahkan layout Compact/Mobile (< 840px) dan Wide/Desktop (>= 840px)
/// berdasarkan lebar jendela penuh agar Shell dan konten di dalamnya selalu sinkron,
/// serta menghitung jumlah kolom grid menu dengan ukuran kartu yang konsisten.
class ResponsiveLayout extends StatelessWidget {
  const ResponsiveLayout({
    super.key,
    required this.portrait,
    required this.landscape,
  });

  /// Ambang lebar minimum jendela agar NavigationRail + panel pesanan samping aktif
  /// tanpa memakan ruang minimal 2 kolom menu.
  static const double landscapeBreakpoint = 840;

  /// Lebar tetap panel pesanan samping (Pesanan Aktif / Pesanan Saya) di mode desktop.
  static const double sidePanelWidth = 320;

  /// Tinggi kartu menu tetap agar ukuran kartu selalu konsisten dan bebas overflow.
  static const double gridTileExtent = 216;

  final Widget portrait;
  final Widget landscape;

  static bool isLandscape(BuildContext context) {
    final inherited = _ResponsiveScope.maybeOf(context);
    if (inherited != null) return inherited;
    return MediaQuery.sizeOf(context).width >= landscapeBreakpoint;
  }

  /// Menghitung jumlah kolom grid secara dinamis (`2, 3, 4, 5, 6...`) sesuai lebar area
  /// katalog, dengan minimal 2 kolom (seperti tampilan mobile) dan lebar kartu konsisten.
  static int calculateGridColumns(
    double availableWidth, {
    double horizontalPadding = 28,
    double spacing = 12,
    double targetTileWidth = 168,
  }) {
    final usable = (availableWidth - horizontalPadding).clamp(
      0.0,
      double.infinity,
    );
    return ((usable + spacing) / (targetTileWidth + spacing)).floor().clamp(
      2,
      10,
    );
  }

  @override
  Widget build(BuildContext context) {
    final inherited = _ResponsiveScope.maybeOf(context);
    if (inherited != null) {
      return inherited ? landscape : portrait;
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= landscapeBreakpoint;
        return _ResponsiveScope(
          isWide: isWide,
          child: isWide ? landscape : portrait,
        );
      },
    );
  }
}

class _ResponsiveScope extends InheritedWidget {
  const _ResponsiveScope({required this.isWide, required super.child});

  final bool isWide;

  static bool? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<_ResponsiveScope>()
        ?.isWide;
  }

  @override
  bool updateShouldNotify(_ResponsiveScope oldWidget) =>
      isWide != oldWidget.isWide;
}
