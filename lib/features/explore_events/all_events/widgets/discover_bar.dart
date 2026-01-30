import 'package:flutter/material.dart';
import 'package:spectraven/common/components/new/my_input.dart';
import 'package:spectraven/common/components/round_gradient_button.dart';
import 'package:spectraven/core/constants/ui_constants.dart';

class DiscoverEventBar extends StatefulWidget {
  final Function(Map<String, String?>) onFilterChanged;
  const DiscoverEventBar({super.key, required this.onFilterChanged});

  @override
  // ignore: library_private_types_in_public_api
  _DiscoverEventBarState createState() => _DiscoverEventBarState();
}

class _DiscoverEventBarState extends State<DiscoverEventBar> {
  final List<String> _allLabels = [
    "Location Radius",
    'Date Range',
    // 'Price Range',
    // 'Availability',
    // 'Audience',
    // 'Host/Vendor'
  ];

  String? _openDropdown;
  final Map<String, String?> _selectedValues = {};
  final Map<String, String?> _tempValues = {}; // Temporary values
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
    _overlayEntry?.remove();
    _overlayEntry = null;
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
            color: Colors.transparent,
            elevation: 4.0,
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
            // Toggle Availability
            _selectedValues[label] = isActive ? null : 'Available';
            _applyFilters();
          } else if (isActive) {
            // Deactivate the label
            _selectedValues[label] = null;
            _tempValues[label] = null;
            _openDropdown = null;
            _removeOverlay();
            _applyFilters();
          } else {
            // Show dropdown for inactive label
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
              ? ColorConstants.primaryBlue
              : ColorConstants.primaryBlue.withOpacity(0.1),
          border: Border.all(
            color: ColorConstants.primaryBlue,
            width: 1,
          ),
          borderRadius: BorderRadius.circular(12.0),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _selectedValues[label] ?? label,
              style: TextStyle(
                color: isActive ? Colors.white : ColorConstants.primaryBlue,
                fontWeight: FontWeight.w400,
                fontSize: 16,
              ),
            ),
            if (label != 'Availability' && !isActive)
              Icon(
                _openDropdown == label
                    ? Icons.arrow_drop_up
                    : Icons.arrow_drop_down,
                color: ColorConstants.primaryBlue,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildDropdownContent(String label) {
    switch (label) {
      case 'Location Radius':
        return _buildLocationRadiusDropdown();
      case 'Date Range':
        return _buildDateRangeDropdown();
      case 'Price Range':
        return _buildPriceRangeDropdown();
      default:
        return Container(); // Placeholder for other dropdowns
    }
  }

  Widget _buildLocationRadiusDropdown() {
    TextEditingController _controller =
        TextEditingController(text: _tempValues['Location Radius'] ?? '');
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: ColorConstants.inputBorder),
      ),
      child: Stack(
        children: [
          Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: MyInput(
                        placeholder: 'Enter distance',
                        controller: _controller,
                        onChange: (value) {
                          _tempValues['Location Radius'] = value;
                        },
                      ),
                    ),
                    IconButton(
                      icon: Icon(
                        Icons.close,
                        color: ColorConstants.icon,
                      ),
                      onPressed: () {
                        setState(() {
                          // Reset temp value to the selected value
                          if (_selectedValues['Location Radius'] != null) {
                            _tempValues['Location Radius'] =
                                '${_selectedValues['Location Radius']}';
                          } else {
                            // Clear temp value
                            _tempValues['Location Radius'] = null;
                          }
                          _openDropdown = null;
                          _removeOverlay();
                        });
                      },
                    ),
                  ],
                ),
              ),
              Container(
                height: 1,
                color: const Color(0xFF494949),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    RoundGradientButton(
                      onPressed: () {
                        setState(() {
                          if (_tempValues['Location Radius'] != null &&
                              _tempValues['Location Radius']!.isNotEmpty) {
                            // Update selected value only if there's input
                            _selectedValues['Location Radius'] =
                                '${_tempValues['Location Radius']} miles';
                          }
                          _applyFilters();
                          // Close dropdown
                          _openDropdown = null;
                          _removeOverlay();
                        });
                      },
                      text: 'Show',
                    ),
                  ],
                ),
              ),
            ],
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
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: ColorConstants.inputBorder),
          ),
          child: Stack(
            children: [
              Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 0,
                      vertical: 8,
                    ),
                    child: Column(
                      children: options
                          .map((option) => RadioListTile<String>(
                                title: Text(
                                  option,
                                  style: const TextStyle(
                                    color: ColorConstants.typo,
                                  ),
                                ),
                                value: option,
                                groupValue: _tempValues['Date Range'],
                                activeColor: ColorConstants.primaryBlue,
                                onChanged: (value) {
                                  setStateLocal(() {
                                    _tempValues['Date Range'] = value;
                                  });
                                },
                              ))
                          .toList(),
                    ),
                  ),
                  Container(
                    height: 1,
                    color: ColorConstants.inputBorder,
                  ),
                  Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        RoundGradientButton(
                          onPressed: () {
                            setState(() {
                              _selectedValues['Date Range'] =
                                  _tempValues['Date Range'];
                              _applyFilters();
                              _openDropdown = null;
                              _removeOverlay();
                            });
                          },
                          text: 'Show',
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              Positioned(
                top: 8,
                right: 8,
                child: IconButton(
                  icon: Icon(
                    Icons.close,
                    color: ColorConstants.icon,
                  ),
                  onPressed: () {
                    setState(() {
                      _tempValues['Date Range'] = _selectedValues['Date Range'];
                      _openDropdown = null;
                      _removeOverlay();
                    });
                  },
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
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: ColorConstants.inputBorder),
          ),
          child: Stack(
            children: [
              Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 0,
                      vertical: 8,
                    ),
                    child: Column(
                      children: [
                        ...options
                            .map((option) => RadioListTile<String>(
                                  title: Text(
                                    option,
                                    style: const TextStyle(color: Colors.white),
                                  ),
                                  value: option,
                                  groupValue: _tempValues['Price Range'],
                                  activeColor: ColorConstants.primaryBlue,
                                  onChanged: (value) {
                                    setStateLocal(() {
                                      _tempValues['Price Range'] = value;
                                    });
                                  },
                                ))
                            .toList(),
                      ],
                    ),
                  ),
                  Container(
                    height: 1,
                    color: ColorConstants.inputBorder,
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        RoundGradientButton(
                          onPressed: () {
                            setState(() {
                              _selectedValues['Price Range'] =
                                  _tempValues['Price Range'];
                              _openDropdown = null;
                              _applyFilters();
                              _removeOverlay();
                            });
                          },
                          text: 'Show',
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              Positioned(
                top: 8,
                right: 8,
                child: IconButton(
                  icon: const Icon(
                    Icons.close,
                    color: Color(0xFF9BA2A6),
                  ),
                  onPressed: () {
                    setState(() {
                      _tempValues['Price Range'] =
                          _selectedValues['Price Range'];
                      _openDropdown = null;
                      _removeOverlay();
                    });
                  },
                ),
              )
            ],
          ),
        );
      },
    );
  }
}
