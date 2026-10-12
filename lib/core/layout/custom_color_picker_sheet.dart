import 'package:dblite/core/utils/my_toast.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:gap/gap.dart';
import 'package:google_fonts/google_fonts.dart';

class CustomColorPickerSheet extends StatefulWidget {
  final Color initialColor;
  final ValueChanged<Color> onColorSelected;

  const CustomColorPickerSheet({
    super.key,
    required this.initialColor,
    required this.onColorSelected,
  });

  static Future<Color?> show({
    required BuildContext context,
    required Color initialColor,
  }) {
    return showModalBottomSheet<Color>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (context) => CustomColorPickerSheet(
        initialColor: initialColor,
        onColorSelected: (color) => Navigator.pop(context, color),
      ),
    );
  }

  @override
  State<CustomColorPickerSheet> createState() => _CustomColorPickerSheetState();
}

class _CustomColorPickerSheetState extends State<CustomColorPickerSheet> {
  late HSVColor _hsvColor;
  late TextEditingController _hexController;
  bool _isEditingHex = false;

  static const double _hueThumbSize = 24.0;
  static const double _satValThumbSize = 20.0;

  @override
  void initState() {
    super.initState();
    _hsvColor = HSVColor.fromColor(widget.initialColor);
    _hexController = TextEditingController(text: _colorToHex(_currentColor));
  }

  @override
  void dispose() {
    _hexController.dispose();
    super.dispose();
  }

  Color get _currentColor => _hsvColor.toColor();

  String _colorToHex(Color color) {
    return '#${color.toARGB32().toRadixString(16).padLeft(8, '0').substring(2).toLowerCase()}';
  }

  void _updateHsv(HSVColor hsv) {
    setState(() {
      _hsvColor = hsv;
      if (!_isEditingHex) {
        _hexController.text = _colorToHex(_currentColor);
      }
    });
  }

  void _onHexSubmitted(String val) {
    final clean = val.trim().replaceAll('#', '');
    if (clean.length == 6) {
      final parsed = int.tryParse(clean, radix: 16);
      if (parsed != null) {
        final newColor = Color(0xFF000000 | parsed);
        setState(() {
          _hsvColor = HSVColor.fromColor(newColor);
          _hexController.text = _colorToHex(newColor);
        });
      }
    }
  }

  void _copyToClipboard(String label, String value) {
    Clipboard.setData(ClipboardData(text: value));
    MyToast.success("$label copied to clipboard");
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF202124) : Colors.white;
    final containerBorder = isDark
        ? const Color(0xFF3C4043)
        : const Color(0xFFDADCE0);

    return SafeArea(
      top: false,
      child: Padding(
        padding: REdgeInsets.fromLTRB(
          16,
          0,
          16,
          MediaQuery.of(context).viewInsets.bottom + 16,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Text(
              "Colour picker",
              style: GoogleFonts.outfit(
                fontSize: 16.sp,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : const Color(0xFF202124),
              ),
            ),

            Gap(16.h),

            // Visual Picker Area (Solid Preview + 2D Saturation-Value Canvas)
            ClipRRect(
              borderRadius: BorderRadius.circular(12.r),
              child: SizedBox(
                height: 155.h,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final totalWidth = constraints.maxWidth;
                    final previewWidth = totalWidth * 0.30;
                    final spectrumWidth = totalWidth - previewWidth;
                    final spectrumHeight = constraints.maxHeight;

                    final thumbLeft =
                        (_hsvColor.saturation *
                                (spectrumWidth - _satValThumbSize.r))
                            .clamp(0.0, spectrumWidth - _satValThumbSize.r);
                    final thumbTop =
                        ((1.0 - _hsvColor.value) *
                                (spectrumHeight - _satValThumbSize.r))
                            .clamp(0.0, spectrumHeight - _satValThumbSize.r);

                    return Row(
                      children: [
                        // Left: Current Solid Color Box
                        Container(
                          width: previewWidth,
                          height: spectrumHeight,
                          color: _currentColor,
                        ),

                        // Right: 2D Saturation & Value Spectrum Area
                        SizedBox(
                          width: spectrumWidth,
                          height: spectrumHeight,
                          child: GestureDetector(
                            onPanDown: (details) {
                              _handleSatValGesture(
                                details.localPosition,
                                spectrumWidth,
                                spectrumHeight,
                              );
                            },
                            onPanUpdate: (details) {
                              _handleSatValGesture(
                                details.localPosition,
                                spectrumWidth,
                                spectrumHeight,
                              );
                            },
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                // 1. Base Pure Hue Background
                                Positioned.fill(
                                  child: Container(
                                    color: HSVColor.fromAHSV(
                                      1.0,
                                      _hsvColor.hue,
                                      1.0,
                                      1.0,
                                    ).toColor(),
                                  ),
                                ),

                                // 2. Horizontal Saturation Gradient (White to Transparent)
                                Positioned.fill(
                                  child: Container(
                                    decoration: const BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.centerLeft,
                                        end: Alignment.centerRight,
                                        colors: [
                                          Colors.white,
                                          Colors.transparent,
                                        ],
                                      ),
                                    ),
                                  ),
                                ),

                                // 3. Vertical Value Gradient (Transparent to Black)
                                Positioned.fill(
                                  child: Container(
                                    decoration: const BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [
                                          Colors.transparent,
                                          Colors.black,
                                        ],
                                      ),
                                    ),
                                  ),
                                ),

                                // 4. White Circle Selector Thumb (never clipped)
                                Positioned(
                                  left: thumbLeft,
                                  top: thumbTop,
                                  child: Container(
                                    width: _satValThumbSize.r,
                                    height: _satValThumbSize.r,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: Colors.white,
                                        width: 2.5.r,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withValues(
                                            alpha: 0.5,
                                          ),
                                          blurRadius: 4,
                                          offset: const Offset(0, 1),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),

            Gap(14.h),

            // Rainbow Hue Slider Track (ample vertical height, zero clipping)
            LayoutBuilder(
              builder: (context, constraints) {
                final sliderWidth = constraints.maxWidth;
                final thumbSize = _hueThumbSize.r;
                final availableWidth = sliderWidth - thumbSize;
                final thumbX = (_hsvColor.hue / 360.0 * availableWidth).clamp(
                  0.0,
                  availableWidth,
                );

                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onPanDown: (details) {
                    _handleHueGesture(details.localPosition.dx, sliderWidth);
                  },
                  onPanUpdate: (details) {
                    _handleHueGesture(details.localPosition.dx, sliderWidth);
                  },
                  child: Container(
                    height: 36.h,
                    alignment: Alignment.centerLeft,
                    child: Stack(
                      clipBehavior: Clip.none,
                      alignment: Alignment.centerLeft,
                      children: [
                        // Rainbow gradient bar (centered vertically)
                        Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: thumbSize / 2,
                          ),
                          child: Container(
                            height: 14.h,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(7.r),
                              gradient: const LinearGradient(
                                colors: [
                                  Color(0xFFFF0000),
                                  Color(0xFFFFFF00),
                                  Color(0xFF00FF00),
                                  Color(0xFF00FFFF),
                                  Color(0xFF0000FF),
                                  Color(0xFFFF00FF),
                                  Color(0xFFFF0000),
                                ],
                              ),
                            ),
                          ),
                        ),
                        // Thumb circle (elevated, never clipped)
                        Positioned(
                          left: thumbX,
                          top: (14.h - thumbSize) / 2,
                          child: Container(
                            width: thumbSize,
                            height: thumbSize,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: HSVColor.fromAHSV(
                                1.0,
                                _hsvColor.hue,
                                1.0,
                                1.0,
                              ).toColor(),
                              border: Border.all(
                                color: Colors.white,
                                width: 3.r,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.35),
                                  blurRadius: 5,
                                  offset: const Offset(0, 1.5),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),

            Gap(14.h),

            // HEX Bar
            Container(
              height: 48.h,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10.r),
                border: Border.all(color: containerBorder, width: 1.r),
              ),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  // Floating HEX Label
                  Positioned(
                    top: -7.h,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: Container(
                        color: cardBg,
                        padding: EdgeInsets.symmetric(horizontal: 6.w),
                        child: Text(
                          "HEX",
                          style: GoogleFonts.outfit(
                            fontSize: 10.sp,
                            fontWeight: FontWeight.w600,
                            color: isDark ? Colors.grey[400] : Colors.grey[600],
                          ),
                        ),
                      ),
                    ),
                  ),
                  // Hex Input & Copy
                  Row(
                    children: [
                      Gap(14.w),
                      Expanded(
                        child: TextField(
                          controller: _hexController,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: "monospace",
                            fontSize: 14.sp,
                            fontWeight: FontWeight.w600,
                            color: isDark
                                ? Colors.white
                                : const Color(0xFF202124),
                          ),
                          decoration: const InputDecoration(
                            border: InputBorder.none,
                            isDense: true,
                            contentPadding: EdgeInsets.zero,
                          ),
                          onTap: () => _isEditingHex = true,
                          onSubmitted: (val) {
                            _isEditingHex = false;
                            _onHexSubmitted(val);
                          },
                          onChanged: (val) {
                            if (val.trim().replaceAll('#', '').length == 6) {
                              _onHexSubmitted(val);
                            }
                          },
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.copy_rounded, size: 18),
                        tooltip: "Copy HEX",
                        color: isDark ? Colors.grey[400] : Colors.grey[600],
                        onPressed: () =>
                            _copyToClipboard("HEX", _colorToHex(_currentColor)),
                      ),
                      Gap(4.w),
                    ],
                  ),
                ],
              ),
            ),

            Gap(18.h),

            // Actions: Cancel & Apply
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      padding: EdgeInsets.symmetric(vertical: 12.h),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                      side: BorderSide(color: containerBorder),
                    ),
                    child: Text(
                      "Cancel",
                      style: GoogleFonts.outfit(
                        fontWeight: FontWeight.w600,
                        color: isDark ? Colors.grey[300] : Colors.grey[700],
                      ),
                    ),
                  ),
                ),
                Gap(10.w),
                Expanded(
                  child: FilledButton(
                    onPressed: () => widget.onColorSelected(_currentColor),
                    style: FilledButton.styleFrom(
                      backgroundColor: _currentColor,
                      padding: EdgeInsets.symmetric(vertical: 12.h),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                    ),
                    child: Text(
                      "Apply Color",
                      style: GoogleFonts.outfit(
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _handleSatValGesture(Offset localPosition, double width, double height) {
    final thumbSize = _satValThumbSize.r;
    final usableWidth = width - thumbSize;
    final usableHeight = height - thumbSize;

    final sat = ((localPosition.dx - thumbSize / 2) / usableWidth).clamp(
      0.0,
      1.0,
    );
    final val = (1.0 - ((localPosition.dy - thumbSize / 2) / usableHeight))
        .clamp(0.0, 1.0);
    _updateHsv(_hsvColor.withSaturation(sat).withValue(val));
  }

  void _handleHueGesture(double localDx, double sliderWidth) {
    final thumbSize = _hueThumbSize.r;
    final usableWidth = sliderWidth - thumbSize;
    final ratio = ((localDx - thumbSize / 2) / usableWidth).clamp(0.0, 1.0);
    final hue = ratio * 360.0;
    _updateHsv(_hsvColor.withHue(hue));
  }
}
