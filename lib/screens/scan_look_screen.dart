import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../theme/app_theme.dart';
import '../widgets/bottom_nav_bar.dart';
import '../widgets/dashed_border_box.dart';

class ScanLookScreen extends StatefulWidget {
  final VoidCallback onBack;
  final ValueChanged<int> onTabSelected;

  const ScanLookScreen({
    super.key,
    required this.onBack,
    required this.onTabSelected,
  });

  @override
  State<ScanLookScreen> createState() => _ScanLookScreenState();
}

class _ScanLookScreenState extends State<ScanLookScreen> {
  final ImagePicker _picker = ImagePicker();
  XFile? _uploadedImage;
  bool _isScanning = false;

  Future<void> _pickImage() async {
    try {
      final picked = await _picker.pickImage(source: ImageSource.gallery);
      if (picked != null) {
        setState(() {
          _uploadedImage = picked;
        });
      }
    } catch (e) {
      debugPrint('Error picking image: $e');
    }
  }

  void _onScanPressed() {
    if (_uploadedImage == null) return;
    setState(() {
      _isScanning = true;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppColors.accentPink,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        content: const Row(
          children: [
            Icon(LucideIcons.scan, color: Colors.white, size: 20),
            SizedBox(width: 12),
            Text(
              'Analyzing makeup look & tones...',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
            ),
          ],
        ),
        duration: const Duration(seconds: 2),
      ),
    );

    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() {
          _isScanning = false;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final hasImage = _uploadedImage != null;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 8),
              // Top Bar with Back Button
              Align(
                alignment: Alignment.centerLeft,
                child: GestureDetector(
                  onTap: widget.onBack,
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: const BoxDecoration(
                      color: AppColors.buttonBg,
                      shape: BoxShape.circle,
                    ),
                    child: const Center(
                      child: Icon(
                        LucideIcons.arrowLeft,
                        size: 20,
                        color: AppColors.accentPink,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Title Header
              const Text(
                'Upload a makeup look you love\nand turn it into your own.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 22),

              // Full-Width Tall Dashed Upload Container Area
              Expanded(
                child: GestureDetector(
                  onTap: _pickImage,
                  behavior: HitTestBehavior.opaque,
                  child: DashedBorderContainer(
                    color: AppColors.dashedBorder,
                    strokeWidth: 1.8,
                    dashLength: 7.0,
                    dashGap: 5.0,
                    borderRadius: 32.0,
                    backgroundColor: AppColors.uploadBoxBg,
                    child: hasImage
                        ? Stack(
                            fit: StackFit.expand,
                            children: [
                              Image.file(
                                File(_uploadedImage!.path),
                                fit: BoxFit.cover,
                              ),
                              Positioned(
                                bottom: 14,
                                right: 14,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 7,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.6),
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        LucideIcons.image,
                                        size: 14,
                                        color: Colors.white,
                                      ),
                                      SizedBox(width: 6),
                                      Text(
                                        'Change Photo',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.white,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          )
                        : Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              // Image Icon with Plus Badge
                              SizedBox(
                                width: 72,
                                height: 68,
                                child: Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    const Center(
                                      child: Icon(
                                        LucideIcons.image,
                                        size: 58,
                                        color: AppColors.accentPink,
                                      ),
                                    ),
                                    Positioned(
                                      right: 8,
                                      bottom: 3,
                                      child: Container(
                                        width: 24,
                                        height: 24,
                                        decoration: const BoxDecoration(
                                          color: AppColors.accentPink,
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.add,
                                          size: 16,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),
                              const Text(
                                'Upload a Photo',
                                style: TextStyle(
                                  fontSize: 17.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Scan Action Button
              GestureDetector(
                onTap: hasImage && !_isScanning ? _onScanPressed : null,
                behavior: HitTestBehavior.opaque,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  height: 52,
                  decoration: BoxDecoration(
                    color: hasImage ? AppColors.accentPink : AppColors.disabledBg,
                    borderRadius: BorderRadius.circular(26),
                    boxShadow: hasImage
                        ? const [
                            BoxShadow(
                              color: Color(0x33E0537E),
                              blurRadius: 14,
                              offset: Offset(0, 4),
                            ),
                          ]
                        : null,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        LucideIcons.scan,
                        size: 20,
                        color: hasImage ? Colors.white : AppColors.disabledText,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _isScanning ? 'Scanning...' : 'Scan',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: hasImage ? Colors.white : AppColors.disabledText,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
      bottomNavigationBar: BeautyBottomNavBar(
        selectedIndex: -1,
        onTabSelected: (index) {
          widget.onBack();
          widget.onTabSelected(index);
        },
      ),
    );
  }
}
