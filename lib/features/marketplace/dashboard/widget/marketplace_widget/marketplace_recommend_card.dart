import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class MarketPlaceRecommendCard extends StatelessWidget {
  final String cardName;
  final String cardDescription;
  final String cardImageUrl;
  final Function(String) go;

  const MarketPlaceRecommendCard({super.key, 
    required this.cardName,
    required this.cardDescription,
    required this.cardImageUrl,
    required this.go,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xff1B1B1B),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  height: 136,
                  width: double.infinity,
                  child: Image.asset(
                    cardImageUrl,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: const BoxDecoration(
                    color: Color(0x8C232323),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.favorite_border,
                    color: Color(0xffFF1DA5),
                    size: 14.22,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Wedding Flowers and Decorations',
            style: TextStyle(color: Colors.white, fontSize: 14),
            softWrap: false,
            overflow: TextOverflow.fade,
          ),
          const SizedBox(height: 4),
          RichText(
            text: const TextSpan(
              text: 'from ',
              style: TextStyle(color: Color(0xff9BA2A6), fontSize: 12),
              children: [
                TextSpan(
                  text: '\$200',
                  style: TextStyle(color: Color(0xffFF1DA5), fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0x8C232323),
                  border: Border.all(
                    color: const Color(0xff494949),
                    width: 1,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'Andrew Hilton',
                style: TextStyle(
                  color: Color(0xffEAECED),
                  fontSize: 12,
                  decoration: TextDecoration.underline,
                  decorationColor: Color(0xffEAECED),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
