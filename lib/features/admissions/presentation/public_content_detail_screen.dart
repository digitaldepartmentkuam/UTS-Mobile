import 'package:material_ui/material_ui.dart';
import 'package:flutter_application_1/shared/widgets/universal_app_bar.dart';

import 'package:flutter_application_1/core/config/app_config.dart';
import 'package:flutter_application_1/core/constants/app_colors.dart';
import 'package:flutter_application_1/features/admissions/content/domain/public_content.dart';

/// Пост на весь экран: снимок сверху, затем заголовок и полный текст.
class PublicContentDetailScreen extends StatelessWidget {
  const PublicContentDetailScreen({super.key, required this.item});

  final PublicContentItem item;

  @override
  Widget build(BuildContext context) {
    final image = item.imageUri(AppConfig.apiBaseUrl);
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: UniversalAppBar(
        title: Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          if (image != null)
            AspectRatio(
              aspectRatio: 16 / 9,
              child: ColoredBox(
                color: _mediaBackdrop,
                child: Image.network(
                  image,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  cacheWidth: 1400,
                  errorBuilder: (_, _, _) => const ColoredBox(
                    color: _mediaBackdrop,
                    child: Icon(
                      Icons.photo_outlined,
                      color: AppColors.primary,
                      size: 40,
                    ),
                  ),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 40),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (item.title.isNotEmpty)
                  Text(
                    item.title,
                    style: const TextStyle(
                      color: _postText,
                      fontSize: 28,
                      height: 1.2,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -.6,
                    ),
                  ),
                if (item.body.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(
                    item.body,
                    style: const TextStyle(
                      color: _postText,
                      fontSize: 17,
                      height: 1.6,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

const _postText = AppColors.postText;
const _mediaBackdrop = AppColors.mediaBackdrop;

final admissionPostDecoration = BoxDecoration(
  color: Colors.white,
  borderRadius: BorderRadius.circular(22),
  border: Border.all(color: AppColors.postBorder),
  boxShadow: const [
    BoxShadow(
      color: AppColors.postShadowSoft,
      blurRadius: 2,
      offset: Offset(0, 1),
    ),
    BoxShadow(
      color: AppColors.postShadow,
      blurRadius: 28,
      offset: Offset(0, 10),
      spreadRadius: -10,
    ),
  ],
);
