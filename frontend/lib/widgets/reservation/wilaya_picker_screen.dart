import 'package:flutter/material.dart';
import '../../models/wilaya.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';

/// A simple picker for selecting an Algerian wilaya (province).
/// Used in the reservation flow to capture the required wilayaId.
class WilayaPickerScreen extends StatefulWidget {
  final Wilaya? initialWilaya;

  const WilayaPickerScreen({super.key, this.initialWilaya});

  @override
  State<WilayaPickerScreen> createState() => _WilayaPickerScreenState();
}

class _WilayaPickerScreenState extends State<WilayaPickerScreen> {
  late final TextEditingController _searchController;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Wilaya> get _filteredWilayas {
    if (_searchQuery.isEmpty) {
      return Wilaya.all;
    }
    final query = _searchQuery.toLowerCase();
    return Wilaya.all.where((w) {
      return w.nameFr.toLowerCase().contains(query) ||
          w.nameAr.contains(_searchQuery) ||
          w.code.contains(query);
    }).toList();
  }

  void _selectWilaya(Wilaya wilaya) {
    Navigator.of(context).pop(wilaya);
  }

  @override
  Widget build(BuildContext context) {
    final wilayas = _filteredWilayas;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Sélectionner une wilaya',
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: Column(
        children: [
          Container(
            color: AppColors.primary,
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              0,
              AppSpacing.md,
              AppSpacing.md,
            ),
            child: TextField(
              controller: _searchController,
              onChanged: (value) {
                setState(() {
                  _searchQuery = value;
                });
              },
              style: AppTextStyles.inputText,
              decoration: InputDecoration(
                hintText: 'Rechercher...',
                hintStyle: AppTextStyles.inputPlaceholder,
                prefixIcon: const Icon(Icons.search, color: AppColors.textSecondary),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
              ),
            ),
          ),
          Expanded(
            child: wilayas.isEmpty
                ? Center(
                    child: Text(
                      'Aucune wilaya trouvée',
                      style: AppTextStyles.inputPlaceholder,
                    ),
                  )
                : ListView.builder(
                    itemCount: wilayas.length,
                    itemBuilder: (context, index) {
                      final wilaya = wilayas[index];
                      final isSelected = widget.initialWilaya?.id == wilaya.id;

                      return ListTile(
                        onTap: () => _selectWilaya(wilaya),
                        leading: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Center(
                            child: Text(
                              wilaya.code,
                              style: AppTextStyles.helperHint.copyWith(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        title: Text(
                          wilaya.nameFr,
                          style: AppTextStyles.inputText.copyWith(
                            fontWeight: isSelected
                                ? FontWeight.w600
                                : FontWeight.normal,
                          ),
                        ),
                        subtitle: Text(
                          wilaya.nameAr,
                          style: AppTextStyles.helperHint.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        trailing: isSelected
                            ? const Icon(Icons.check_circle, color: AppColors.primary)
                            : null,
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
