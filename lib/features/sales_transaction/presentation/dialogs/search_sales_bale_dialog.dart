import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/sales_transaction_provider.dart';

class SearchSalesBaleDialog extends ConsumerStatefulWidget {
  final Set<String> selectedBaleIds;

  const SearchSalesBaleDialog({super.key, required this.selectedBaleIds});

  @override
  ConsumerState<SearchSalesBaleDialog> createState() =>
      _SearchSalesBaleDialogState();
}

class _SearchSalesBaleDialogState extends ConsumerState<SearchSalesBaleDialog> {
  final _searchController = TextEditingController();

  String _search = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _money(double amount) {
    return '₱${amount.toStringAsFixed(2)}';
  }

  @override
  Widget build(BuildContext context) {
    final balesState = ref.watch(availableSalesBalesProvider);

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: SizedBox(
        width: 1000,
        height: 580,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.search, color: Color(0xFF2563EB)),
                  const SizedBox(width: 10),
                  const Text(
                    'Search Item',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const Spacer(),
                  IconButton(
                    tooltip: 'Refresh',
                    onPressed: () {
                      ref.invalidate(availableSalesBalesProvider);
                    },
                    icon: const Icon(Icons.refresh),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () {
                      Navigator.of(context).pop();
                    },
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _searchController,
                autofocus: true,
                decoration: InputDecoration(
                  hintText: 'Search brand, mat code, bale code or description',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: IconButton(
                    onPressed: () {
                      _searchController.clear();

                      setState(() {
                        _search = '';
                      });
                    },
                    icon: const Icon(Icons.clear),
                  ),
                  border: const OutlineInputBorder(),
                ),
                onChanged: (value) {
                  setState(() {
                    _search = value.trim().toLowerCase();
                  });
                },
              ),
              const SizedBox(height: 16),
              Expanded(
                child: balesState.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (error, stackTrace) => Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('Unable to load available items.'),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: () {
                            ref.invalidate(availableSalesBalesProvider);
                          },
                          icon: const Icon(Icons.refresh),
                          label: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                  data: (bales) {
                    final filtered = bales.where((bale) {
                      if (widget.selectedBaleIds.contains(bale.id)) {
                        return false;
                      }

                      return bale.brand.toLowerCase().contains(_search) ||
                          bale.matCode.toLowerCase().contains(_search) ||
                          bale.baleCode.toLowerCase().contains(_search) ||
                          bale.description.toLowerCase().contains(_search);
                    }).toList();

                    if (filtered.isEmpty) {
                      return const Center(
                        child: Text('No available items found.'),
                      );
                    }

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${filtered.length} available items',
                          style: const TextStyle(color: Color(0xFF64748B)),
                        ),
                        const SizedBox(height: 8),
                        Expanded(
                          child: LayoutBuilder(
                            builder: (context, constraints) {
                              return SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: ConstrainedBox(
                                  constraints: BoxConstraints(
                                    minWidth: constraints.maxWidth,
                                  ),
                                  child: SingleChildScrollView(
                                    child: DataTable(
                                      headingRowHeight: 38,
                                      dataRowMinHeight: 36,
                                      dataRowMaxHeight: 44,
                                      columnSpacing: 20,
                                      columns: const [
                                        DataColumn(label: Text('Brand')),
                                        DataColumn(label: Text('Mat Code')),
                                        DataColumn(label: Text('Bale Code')),
                                        DataColumn(label: Text('Description')),
                                        DataColumn(
                                          label: Text('Selling Price'),
                                          numeric: true,
                                        ),
                                        DataColumn(label: Text('Action')),
                                      ],
                                      rows: filtered.map((bale) {
                                        return DataRow(
                                          cells: [
                                            DataCell(Text(bale.brand)),
                                            DataCell(Text(bale.matCode)),
                                            DataCell(Text(bale.baleCode)),
                                            DataCell(
                                              SizedBox(
                                                width: 200,
                                                child: Text(
                                                  bale.description,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              ),
                                            ),
                                            DataCell(
                                              Text(_money(bale.sellingPrice)),
                                            ),
                                            DataCell(
                                              TextButton.icon(
                                                onPressed: () {
                                                  Navigator.of(context)
                                                      .pop(bale);
                                                },
                                                icon: const Icon(
                                                  Icons.add,
                                                  size: 16,
                                                ),
                                                label: const Text('Select'),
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
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
