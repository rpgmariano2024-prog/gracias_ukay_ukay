import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../authentication/presentation/providers/auth_provider.dart';
import '../../domain/entities/brand.dart';
import '../dialogs/brand_form_dialog.dart';
import '../providers/brand_provider.dart';

enum _BrandFilter { all, active, inactive }

class BrandMasterScreen extends ConsumerStatefulWidget {
  const BrandMasterScreen({super.key});

  @override
  ConsumerState<BrandMasterScreen> createState() => _BrandMasterScreenState();
}

class _BrandMasterScreenState extends ConsumerState<BrandMasterScreen> {
  final _searchController = TextEditingController();

  _BrandFilter _filter = _BrandFilter.all;

  static const _blue = Color(0xFF2563EB);
  static const _green = Color(0xFF16A34A);
  static const _gray = Color(0xFF64748B);
  static const _border = Color(0xFFE2E8F0);

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Brand> _filterBrands(List<Brand> brands) {
    final keyword = _searchController.text.trim().toLowerCase();

    return brands.where((brand) {
      final matchesSearch =
          brand.brandName.toLowerCase().contains(keyword) ||
          brand.brandPrefix.toLowerCase().contains(keyword);

      final matchesStatus = switch (_filter) {
        _BrandFilter.all => true,
        _BrandFilter.active => brand.isActive,
        _BrandFilter.inactive => !brand.isActive,
      };

      return matchesSearch && matchesStatus;
    }).toList();
  }

  Future<void> _openForm({Brand? brand}) async {
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => BrandFormDialog(brand: brand),
    );

    if (saved != true || !mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          brand == null
              ? 'Brand added successfully.'
              : 'Brand updated successfully.',
        ),
      ),
    );
  }

  Widget _filterChip(String label, _BrandFilter filter) {
    return ChoiceChip(
      label: Text(label, style: const TextStyle(fontSize: 12)),
      selected: _filter == filter,
      visualDensity: VisualDensity.compact,
      onSelected: (_) => setState(() => _filter = filter),
    );
  }

  Widget _statusBadge(bool isActive) {
    final color = isActive ? _green : _gray;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        isActive ? 'ACTIVE' : 'INACTIVE',
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildTable(List<Brand> brands) {
    if (brands.isEmpty) {
      return const Center(child: Text('No brands found.'));
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: constraints.maxWidth),
              child: DataTable(
                headingRowHeight: 36,
                dataRowMinHeight: 42,
                dataRowMaxHeight: 48,
                horizontalMargin: 12,
                columnSpacing: 24,

                headingRowColor: const WidgetStatePropertyAll(
                  Color(0xFFF1F5F9),
                ),

                columns: const [
                  DataColumn(label: Text('Brand Name')),
                  DataColumn(label: Text('Brand Prefix')),
                  DataColumn(label: Text('Status')),
                  DataColumn(label: Text('Action')),
                ],

                rows: brands.map((brand) {
                  return DataRow(
                    cells: [
                      DataCell(
                        SizedBox(
                          width: 260,
                          child: Tooltip(
                            message: brand.brandName,
                            child: Text(
                              brand.brandName,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w500,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ),
                      ),

                      DataCell(Text(brand.brandPrefix)),

                      DataCell(_statusBadge(brand.isActive)),

                      DataCell(
                        TextButton.icon(
                          onPressed: () => _openForm(brand: brand),
                          icon: const Icon(Icons.edit_outlined, size: 16),
                          label: const Text('Edit'),
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildContent(List<Brand> brands) {
    final filtered = _filterBrands(brands);

    final activeCount = brands.where((brand) => brand.isActive).length;

    final inactiveCount = brands.length - activeCount;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            return Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: constraints.maxWidth < 250
                      ? constraints.maxWidth
                      : 250,
                  child: TextField(
                    controller: _searchController,
                    onChanged: (_) => setState(() {}),
                    style: const TextStyle(fontSize: 13),
                    decoration: InputDecoration(
                      hintText: 'Search brand or prefix...',
                      isDense: true,
                      border: const OutlineInputBorder(),

                      prefixIcon: const Icon(Icons.search, size: 18),

                      suffixIcon: _searchController.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Clear search',
                              icon: const Icon(Icons.close, size: 16),
                              onPressed: () {
                                setState(_searchController.clear);
                              },
                            ),

                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 10,
                      ),
                    ),
                  ),
                ),

                _filterChip('All (${brands.length})', _BrandFilter.all),

                _filterChip('Active ($activeCount)', _BrandFilter.active),

                _filterChip('Inactive ($inactiveCount)', _BrandFilter.inactive),

                OutlinedButton.icon(
                  onPressed: () => ref.invalidate(brandMasterListProvider),
                  icon: const Icon(Icons.refresh, size: 17),
                  label: const Text('Refresh'),
                ),

                FilledButton.icon(
                  onPressed: () => _openForm(),
                  style: FilledButton.styleFrom(backgroundColor: _blue),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Add Brand'),
                ),
              ],
            );
          },
        ),

        const SizedBox(height: 8),

        Expanded(
          child: Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: _border),
            ),
            child: Column(
              children: [
                Expanded(child: _buildTable(filtered)),

                const Divider(height: 1),

                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Showing ${filtered.length} of ${brands.length} brands',
                      style: const TextStyle(fontSize: 12, color: _gray),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final user = auth.asData?.value;

    if (auth.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (user == null || !user.isActive || !user.isOwner) {
      return const Center(child: Text('Owner access required.'));
    }

    final brands = ref.watch(brandMasterListProvider);

    return Padding(
      padding: const EdgeInsets.all(8),
      child: brands.when(
        data: _buildContent,

        loading: () => const Center(child: CircularProgressIndicator()),

        error: (error, stackTrace) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Unable to load brands.'),

              const SizedBox(height: 8),

              OutlinedButton.icon(
                onPressed: () => ref.invalidate(brandMasterListProvider),
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
