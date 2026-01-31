import 'package:go_router/go_router.dart';
import 'package:spectraven/core/constants/ui_constants.dart';
import 'package:flutter/material.dart';

class MarketPlaceCategoryCard extends StatelessWidget {
  final String categoryName;
  final String categoryDescription;
  final String categoryImageUrl;

  const MarketPlaceCategoryCard({super.key, 
    required this.categoryName,
    required this.categoryDescription,
    required this.categoryImageUrl,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        switch (categoryName) {
          case 'Venues':
            context.push('/marketplace/venues');
            break;
          case 'Catering':
            context.push('/marketplace/caterings');
            break;
          case 'Decorations':
            context.push('/marketplace/decorations');
            break;
        }
      },
      child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
              color: const Color(0x8C232323),
              borderRadius: BorderRadius.circular(24)),
          child: Row(
            children: [
              Container(
                  width: 110,
                  height: 110,
                  decoration: BoxDecoration(
                    color: Color(0xff494949),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.asset(
                      categoryImageUrl,
                      fit: BoxFit.cover,
                    ),
                  )),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(categoryName,
                          style: TextStyles.h5
                              .copyWith(color: ColorConstants.primaryBlue)),
                      const SizedBox(height: 8),
                      Text(
                        categoryDescription,
                        style: TextStyles.labelSmall,
                      ),
                    ]),
              ),
            ],
          )),
    );
  }
}
