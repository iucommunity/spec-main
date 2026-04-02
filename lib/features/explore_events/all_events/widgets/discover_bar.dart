import 'package:flutter/material.dart';
import 'package:spectraven/common/components/new/my_input.dart';
import 'package:spectraven/design/tokens.dart';

class DiscoverEventBar extends StatefulWidget {
  final Function(Map<String, String?>) onFilterChanged;
  const DiscoverEventBar({super.key, required this.onFilterChanged});

  @override
  // ignore: library_private_types_in_public_api
  _DiscoverEventBarState createState() => _DiscoverEventBarState();
}

class _DiscoverEventBarState extends State<DiscoverEventBar> {
  final List<String> _allLabels = [
    'Category',
    'Price Range',
    'Date Range',
    'Location Radius',
  ];

  String? _openDropdown;
  final Map<String, String?> _selectedValues = {};
  final Map<String, String?> _tempValues = {};
  OverlayEntry? _overlayEntry;
  final LayerLink _layerLink = LayerLink();

  void _applyFilters() {
    widget.onFilterChanged(_selectedValues);
  }

  @override
  void initState() {
    super.initState();
    for (var label in _allLabels) {
      _selectedValues[label] = null;
      _tempValues[label] = null;
    }
  }

  @override
  void dispose() {
    _removeOverlay();
    super.dispose();
  }

  void _removeOverlay() {
    final entry = _overlayEntry;
    _overlayEntry = null;
    entry?.remove();
    entry?.dispose();
  }

  void _showOverlay(BuildContext context, String label) {
    _removeOverlay();

    final overlay = Overlay.of(context);
    final renderBox = context.findRenderObject() as RenderBox;
    final size = renderBox.size;

    _overlayEntry = OverlayEntry(
      builder: (context) => Positioned(
        width: size.width,
        child: CompositedTransformFollower(
          link: _layerLink,
          showWhenUnlinked: false,
          offset: Offset(0.0, size.height),
          child: Material(
            type: MaterialType.transparency,
            child: _buildDropdownContent(label),
          ),
        ),
      ),
    );

    overlay.insert(_overlayEntry!);
  }

  @override
  Widget build(BuildContext context) {
    return CompositedTransformTarget(
      link: _layerLink,
      child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 8),
            child: Row(
              children: [
                ..._selectedValues.entries
                    .where((entry) => entry.value != null)
                    .map((entry) => _buildLabel(entry.key)),
                ..._allLabels
                    .where((label) => _selectedValues[label] == null)
                    .map((label) => _buildLabel(label)),
              ],
            ),
          )),
    );
  }

  Widget _buildLabel(String label) {
    bool isActive = _selectedValues[label] != null;
    return GestureDetector(
      onTap: () {
        setState(() {
          if (label == 'Availability') {
            _selectedValues[label] = isActive ? null : 'Available';
            _applyFilters();
          } else if (isActive) {
            _selectedValues[label] = null;
            _tempValues[label] = null;
            _openDropdown = null;
            _removeOverlay();
            _applyFilters();
          } else {
            if (_openDropdown == label) {
              _openDropdown = null;
              _removeOverlay();
            } else {
              _openDropdown = label;
              _showOverlay(context, label);
            }
          }
        });
      },
      child: Container(
        margin: const EdgeInsets.only(right: 8.0),
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
        decoration: BoxDecoration(
          color: isActive
              ? AppColors.primary
              : AppColors.primary.withValues(alpha: 0.1),
          border: Border.all(
            color: isActive
                ? AppColors.primary
                : AppColors.glassBorder,
          ),
          borderRadius: BorderRadius.circular(AppRadii.sm),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _selectedValues[label] ?? label,
              style: TextStyle(
                color: isActive ? Colors.white : AppColors.textSecondary,
                fontWeight: FontWeight.w500,
                fontSize: 14,
              ),
            ),
            if (label != 'Availability' && !isActive) ...[
              const SizedBox(width: 4),
              Icon(
                _openDropdown == label
                    ? Icons.keyboard_arrow_up_rounded
                    : Icons.keyboard_arrow_down_rounded,
                color: AppColors.textSecondary,
                size: 18,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildDropdownContent(String label) {
    switch (label) {
      case 'Category':
        return _buildCategoryDropdown();
      case 'Price Range':
        return _buildPriceRangeDropdown();
      case 'Date Range':
        return _buildDateRangeDropdown();
      case 'Location Radius':
        return _buildLocationRadiusDropdown();
      default:
        return Container();
    }
  }

  Widget _buildCategoryDropdown() {
    final List<String> options = [
      'Music & Concerts',
      'Sports & Fitness',
      'Arts & Exhibitions',
      'Food & Drink',
      'Workshops & Networking',
    ];
    return StatefulBuilder(
      builder: (BuildContext context, StateSetter setStateLocal) {
        return Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadii.md),
            border: Border.all(color: AppColors.glassBorder),
            boxShadow: AppEffects.cardShadow,
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    const Icon(Icons.category_outlined,
                        color: AppColors.primary, size: 18),
                    const SizedBox(width: 8),
                    const Text('Select Category',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary,
                        )),
                    const Spacer(),
                    GestureDetector(
                      onTap: () {
                        setState(() {
                          _tempValues['Category'] =
                              _selectedValues['Category'];
                          _openDropdown = null;
                          _removeOverlay();
                        });
                      },
                      child: const Icon(Icons.close_rounded,
                          color: AppColors.textMuted, size: 20),
                    ),
                  ],
                ),
              ),
              Container(height: 1, color: AppColors.divider),
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                child: Column(
                  children: options.map((option) {
                    final isSelected = _tempValues['Category'] == option;
                    return GestureDetector(
                      onTap: () {
                        setStateLocal(() {
                          _tempValues['Category'] = option;
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 12),
                        margin: const EdgeInsets.symmetric(
                            horizontal: 4, vertical: 2),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.primary.withValues(alpha: 0.08)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(AppRadii.xs),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 18,
                              height: 18,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: isSelected
                                      ? AppColors.primary
                                      : AppColors.textMuted,
                                  width: 2,
                                ),
                              ),
                              child: isSelected
                                  ? Center(
                                      child: Container(
                                        width: 8,
                                        height: 8,
                                        decoration: const BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                    )
                                  : null,
                            ),
                            const SizedBox(width: 12),
                            Text(
                              option,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: isSelected
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                                color: isSelected
                                    ? AppColors.textPrimary
                                    : AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              Container(height: 1, color: AppColors.divider),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    _buildShowButton(onPressed: () {
                      setState(() {
                        _selectedValues['Category'] =
                            _tempValues['Category'];
                        _applyFilters();
                        _openDropdown = null;
                        _removeOverlay();
                      });
                    }),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildLocationRadiusDropdown() {
    TextEditingController controller =
        TextEditingController(text: _tempValues['Location Radius'] ?? '');
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(color: AppColors.glassBorder),
        boxShadow: AppEffects.cardShadow,
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                const Icon(Icons.location_on_outlined,
                    color: AppColors.primary, size: 20),
                const SizedBox(width: 8),
                const Text('Distance (miles)',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textSecondary,
                    )),
                const Spacer(),
                GestureDetector(
                  onTap: () {
                    setState(() {
                      if (_selectedValues['Location Radius'] != null) {
                        _tempValues['Location Radius'] =
                            '${_selectedValues['Location Radius']}';
                      } else {
                        _tempValues['Location Radius'] = null;
                      }
                      _openDropdown = null;
                      _removeOverlay();
                    });
                  },
                  child: const Icon(Icons.close_rounded,
                      color: AppColors.textMuted, size: 20),
                ),
              ],
            ),
          ),
          Container(height: 1, color: AppColors.divider),
          Padding(
            padding: const EdgeInsets.all(12),
            child: MyInput(
              placeholder: 'Enter distance',
              controller: controller,
              keyboardType: TextInputType.number,
              onChange: (value) {
                _tempValues['Location Radius'] = value;
              },
            ),
          ),
          Container(height: 1, color: AppColors.divider),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                _buildShowButton(onPressed: () {
                  setState(() {
                    if (_tempValues['Location Radius'] != null &&
                        _tempValues['Location Radius']!.isNotEmpty) {
                      _selectedValues['Location Radius'] =
                          '${_tempValues['Location Radius']} miles';
                    }
                    _applyFilters();
                    _openDropdown = null;
                    _removeOverlay();
                  });
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDateRangeDropdown() {
    List<String> options = [
      'Tomorrow',
      'Next 2 Days',
      'Next Week',
      'Next Month',
      'Anytime',
    ];
    return StatefulBuilder(
      builder: (BuildContext context, StateSetter setStateLocal) {
        return Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadii.md),
            border: Border.all(color: AppColors.glassBorder),
            boxShadow: AppEffects.cardShadow,
          ),
          child: Column(
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    const Icon(Icons.calendar_today_rounded,
                        color: AppColors.primary, size: 18),
                    const SizedBox(width: 8),
                    const Text('Select Range',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary,
                        )),
                    const Spacer(),
                    GestureDetector(
                      onTap: () {
                        setState(() {
                          _tempValues['Date Range'] =
                              _selectedValues['Date Range'];
                          _openDropdown = null;
                          _removeOverlay();
                        });
                      },
                      child: const Icon(Icons.close_rounded,
                          color: AppColors.textMuted, size: 20),
                    ),
                  ],
                ),
              ),
              Container(height: 1, color: AppColors.divider),
              // Options
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                child: Column(
                  children: options.map((option) {
                    final isSelected = _tempValues['Date Range'] == option;
                    return GestureDetector(
                      onTap: () {
                        setStateLocal(() {
                          _tempValues['Date Range'] = option;
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 12),
                        margin: const EdgeInsets.symmetric(
                            horizontal: 4, vertical: 2),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.primary.withValues(alpha: 0.08)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(AppRadii.xs),
                        ),
                        child: Row(
                          children: [
                            // Custom radio
                            Container(
                              width: 18,
                              height: 18,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: isSelected
                                      ? AppColors.primary
                                      : AppColors.textMuted,
                                  width: 2,
                                ),
                              ),
                              child: isSelected
                                  ? Center(
                                      child: Container(
                                        width: 8,
                                        height: 8,
                                        decoration: const BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                    )
                                  : null,
                            ),
                            const SizedBox(width: 12),
                            Text(
                              option,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: isSelected
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                                color: isSelected
                                    ? AppColors.textPrimary
                                    : AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              Container(height: 1, color: AppColors.divider),
              // Show button
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    _buildShowButton(onPressed: () {
                      setState(() {
                        _selectedValues['Date Range'] =
                            _tempValues['Date Range'];
                        _applyFilters();
                        _openDropdown = null;
                        _removeOverlay();
                      });
                    }),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPriceRangeDropdown() {
    List<String> options = [
      'Free',
      '\$0 - \$50',
      '\$50 - \$100',
      '\$100 - \$200',
      '\$200 - \$500',
      '+\$500'
    ];
    return StatefulBuilder(
      builder: (BuildContext context, StateSetter setStateLocal) {
        return Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadii.md),
            border: Border.all(color: AppColors.glassBorder),
            boxShadow: AppEffects.cardShadow,
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    const Icon(Icons.attach_money_rounded,
                        color: AppColors.primary, size: 18),
                    const SizedBox(width: 8),
                    const Text('Select Range',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary,
                        )),
                    const Spacer(),
                    GestureDetector(
                      onTap: () {
                        setState(() {
                          _tempValues['Price Range'] =
                              _selectedValues['Price Range'];
                          _openDropdown = null;
                          _removeOverlay();
                        });
                      },
                      child: const Icon(Icons.close_rounded,
                          color: AppColors.textMuted, size: 20),
                    ),
                  ],
                ),
              ),
              Container(height: 1, color: AppColors.divider),
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                child: Column(
                  children: options.map((option) {
                    final isSelected = _tempValues['Price Range'] == option;
                    return GestureDetector(
                      onTap: () {
                        setStateLocal(() {
                          _tempValues['Price Range'] = option;
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 12),
                        margin: const EdgeInsets.symmetric(
                            horizontal: 4, vertical: 2),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.primary.withValues(alpha: 0.08)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(AppRadii.xs),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 18,
                              height: 18,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: isSelected
                                      ? AppColors.primary
                                      : AppColors.textMuted,
                                  width: 2,
                                ),
                              ),
                              child: isSelected
                                  ? Center(
                                      child: Container(
                                        width: 8,
                                        height: 8,
                                        decoration: const BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                    )
                                  : null,
                            ),
                            const SizedBox(width: 12),
                            Text(
                              option,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: isSelected
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                                color: isSelected
                                    ? AppColors.textPrimary
                                    : AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              Container(height: 1, color: AppColors.divider),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    _buildShowButton(onPressed: () {
                      setState(() {
                        _selectedValues['Price Range'] =
                            _tempValues['Price Range'];
                        _openDropdown = null;
                        _applyFilters();
                        _removeOverlay();
                      });
                    }),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildShowButton({required VoidCallback onPressed}) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
        decoration: BoxDecoration(
          gradient: AppGradients.primary,
          borderRadius: BorderRadius.circular(AppRadii.pill),
          boxShadow: AppEffects.glowShadow,
        ),
        child: const Text(
          'Show',
          style: TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
