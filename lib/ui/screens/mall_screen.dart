import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:universal_html/html.dart' as html;

import '../../config/api_config.dart';
import '../../services/admin_api.dart';
import '../../services/image_upload_service.dart';
import '../../services/localization_service.dart';
import '../../theme/app_theme.dart';
import '../widgets/admin_buttons.dart';

class MallManagementScreen extends StatefulWidget {
  const MallManagementScreen({super.key});

  @override
  State<MallManagementScreen> createState() => _MallManagementScreenState();
}

class _MallManagementScreenState extends State<MallManagementScreen> {
  final TextEditingController _productSearchController = TextEditingController();
  final TextEditingController _orderSearchController = TextEditingController();
  List<MallProduct> _products = const [];
  List<MallOrder> _orders = const [];
  bool _loading = true;
  MallProduct? _selectedProduct;
  MallOrder? _selectedOrder;
  Map<String, dynamic> _metrics = {};

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _showEditProductDialog(MallProduct product) {
    final nameController = TextEditingController(text: product.name);
    final priceController = TextEditingController(text: product.price);
    final inventoryController = TextEditingController(text: product.inventory.toString());
    final categoryController = TextEditingController(text: product.category);
    final descriptionController = TextEditingController(text: product.description ?? '');
    // Normalize status - backend uses 'live', UI uses 'active'
    String status = product.status == 'live' ? 'active' : product.status;
    // Ensure status is one of the valid options
    if (!['active', 'paused', 'archived'].contains(status)) {
      status = 'active';
    }

    showDialog(
      context: context,
      builder: (context) {
        MallProduct? updatedProduct;
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return Dialog(
              backgroundColor: Theme.of(context).cardColor,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              child: Container(
                width: MediaQuery.of(context).size.width * 0.95,
                constraints: const BoxConstraints(maxWidth: 500, maxHeight: 550),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Header
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: const Color(0xFF3B82F6).withValues(alpha: 0.1),
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: const Color(0xFF3B82F6).withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(Icons.edit_outlined, color: Color(0xFF3B82F6)),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(context.tr('edit_product'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                          ),
                          IconButton(
                            onPressed: () => Navigator.pop(context),
                            icon: const Icon(Icons.close),
                          ),
                        ],
                      ),
                    ),
                    // Content
                    Flexible(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          children: [
                            TextField(
                              controller: nameController,
                              decoration: InputDecoration(
                                labelText: context.tr('product_name'),
                                filled: true,
                                fillColor: Colors.white.withValues(alpha: 0.05),
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1))),
                                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF3B82F6))),
                              ),
                            ),
                            const SizedBox(height: 16),
                            TextField(
                              controller: descriptionController,
                              decoration: InputDecoration(
                                labelText: context.tr('description'),
                                hintText: 'Product description for users',
                                filled: true,
                                fillColor: Colors.white.withValues(alpha: 0.05),
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1))),
                                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF3B82F6))),
                              ),
                              maxLines: 2,
                            ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: priceController,
                                    decoration: InputDecoration(
                                      labelText: context.tr('price'),
                                      suffixText: 'KCC',
                                      filled: true,
                                      fillColor: Colors.white.withValues(alpha: 0.05),
                                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1))),
                                      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF3B82F6))),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: TextField(
                                    controller: inventoryController,
                                    decoration: InputDecoration(
                                      labelText: context.tr('inventory'),
                                      filled: true,
                                      fillColor: Colors.white.withValues(alpha: 0.05),
                                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1))),
                                      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF3B82F6))),
                                    ),
                                    keyboardType: TextInputType.number,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            TextField(
                              controller: categoryController,
                              decoration: InputDecoration(
                                labelText: context.tr('category'),
                                filled: true,
                                fillColor: Colors.white.withValues(alpha: 0.05),
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1))),
                                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF3B82F6))),
                              ),
                            ),
                            const SizedBox(height: 16),
                            DropdownButtonFormField<String>(
                              value: status,
                              decoration: InputDecoration(
                                labelText: context.tr('status'),
                                filled: true,
                                fillColor: Colors.white.withValues(alpha: 0.05),
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1))),
                                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF3B82F6))),
                              ),
                              dropdownColor: Theme.of(context).cardColor,
                              items: [
                                DropdownMenuItem(value: 'active', child: Text(context.tr('active'))),
                                DropdownMenuItem(value: 'paused', child: Text(context.tr('paused'))),
                                DropdownMenuItem(value: 'archived', child: Text(context.tr('archived'))),
                              ],
                              onChanged: (value) => setDialogState(() => status = value ?? status),
                            ),
                          ],
                        ),
                      ),
                    ),
                    // Footer
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        border: Border(top: BorderSide(color: Colors.white.withValues(alpha: 0.1))),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton(onPressed: () => Navigator.pop(context), child: Text(context.tr('cancel'))),
                          const SizedBox(width: 12),
                          ElevatedButton.icon(
                            onPressed: () async {
                              final updates = <String, dynamic>{
                                'name': nameController.text,
                                'description': descriptionController.text.isEmpty ? null : descriptionController.text,
                                'price': priceController.text.replaceAll(RegExp(r'[^0-9.]'), ''),
                                'inventory': int.tryParse(inventoryController.text) ?? product.inventory,
                                'category': categoryController.text,
                                'status': status == 'active' ? 'live' : status,
                              };
                              
                              Navigator.pop(context);
                              
                              try {
                                await AdminApi.instance.updateProduct(product.id, updates);
                                
                                setState(() {
                                  _products = _products.map((p) {
                                    if (p.id == product.id) {
                                      updatedProduct = p.copyWith(
                                        name: nameController.text,
                                        description: descriptionController.text.isEmpty ? null : descriptionController.text,
                                        price: priceController.text,
                                        inventory: int.tryParse(inventoryController.text) ?? product.inventory,
                                        category: categoryController.text,
                                        status: status == 'active' ? 'live' : status,
                                      );
                                      return updatedProduct!;
                                    }
                                    return p;
                                  }).toList();
                                  if (_selectedProduct?.id == product.id) {
                                    _selectedProduct = updatedProduct;
                                  }
                                });
                                
                                if (mounted) {
                                  ScaffoldMessenger.of(this.context).showSnackBar(
                                    SnackBar(content: Text(context.tr('product_update_success')), backgroundColor: Colors.green),
                                  );
                                }
                              } catch (e) {
                                if (mounted) {
                                  ScaffoldMessenger.of(this.context).showSnackBar(
                                    SnackBar(content: Text(context.tr('product_update_error').replaceAll('{error}', e.toString())), backgroundColor: Colors.red),
                                  );
                                }
                              }
                            },
                            icon: const Icon(Icons.check),
                            label: Text(context.tr('save_changes')),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF3B82F6),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _confirmRemoveProduct(MallProduct product) {
    final messenger = ScaffoldMessenger.of(context);
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(context.tr('delete_product')),
          content: Text(context.tr('delete_product_permanent_confirm').replaceAll('{name}', product.name)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: Text(context.tr('cancel'))),
            FilledButton.tonal(
              onPressed: () async {
                Navigator.pop(dialogContext);
                try {
                  await AdminApi.instance.deleteProduct(product.id);
                  setState(() {
                    _products = _products.where((p) => p.id != product.id).toList();
                    if (_selectedProduct?.id == product.id) {
                      _selectedProduct = null;
                    }
                  });
                  if (mounted) {
                    messenger.showSnackBar(
                      SnackBar(content: Text(context.tr('product_deleted_success'))),
                    );
                  }
                } catch (e) {
                  if (mounted) {
                    messenger.showSnackBar(
                      SnackBar(content: Text(context.tr('product_delete_error').replaceAll('{error}', e.toString())), backgroundColor: Colors.red),
                    );
                  }
                }
              },
              child: Text(context.tr('delete')),
            ),
          ],
        );
      },
    );
  }

  void _toggleProductStatus(MallProduct product) async {
    final newStatus = product.status == 'paused' ? 'active' : 'paused';
    try {
      await AdminApi.instance.updateProduct(product.id, {'status': newStatus});
      _loadData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.tr('product_status_updated').replaceAll('{status}', newStatus == 'paused' ? context.tr('paused') : context.tr('active')))),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.tr('status_update_error').replaceAll('{error}', e.toString())), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _loadData() async {
    try {
      final results = await Future.wait([
        AdminApi.instance.fetchMallProducts(),
        AdminApi.instance.fetchMallOrders(),
        AdminApi.instance.fetchMallMetrics(),
      ]);
      if (!mounted) return;
      final previousProduct = _selectedProduct;
      final previousOrder = _selectedOrder;
      setState(() {
        _products = results[0] as List<MallProduct>;
        _orders = results[1] as List<MallOrder>;
        _metrics = results[2] as Map<String, dynamic>;
        _loading = false;
        _selectedProduct = _matchSelectedProduct(_products, previousProduct);
        _selectedOrder = _matchSelectedOrder(_orders, previousOrder);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  MallProduct? _matchSelectedProduct(List<MallProduct> products, MallProduct? selection) {
    if (selection == null) return null;
    for (final product in products) {
      if (product.name == selection.name) {
        return product;
      }
    }
    return null;
  }

  MallOrder? _matchSelectedOrder(List<MallOrder> orders, MallOrder? selection) {
    if (selection == null) return null;
    for (final order in orders) {
      if (order.id == selection.id) {
        return order;
      }
    }
    return null;
  }

  void _handleSelectProduct(MallProduct product) {
    setState(() {
      _selectedProduct = _selectedProduct == product ? null : product;
    });
  }

  void _handleSelectOrder(MallOrder order) {
    setState(() {
      _selectedOrder = _selectedOrder?.id == order.id ? null : order;
    });
  }

  void _showCreateProductDialog() {
    final nameController = TextEditingController();
    final descriptionController = TextEditingController();
    final priceController = TextEditingController();
    final inventoryController = TextEditingController();
    final categoryController = TextEditingController();
    String status = 'live';
    Uint8List? imageBytes;
    String? imageName;
    bool isUploading = false;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return Dialog(
              backgroundColor: Theme.of(context).cardColor,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              child: Container(
                width: MediaQuery.of(context).size.width * 0.95,
                constraints: const BoxConstraints(maxWidth: 500, maxHeight: 650),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Header
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF59E0B).withValues(alpha: 0.1),
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF59E0B).withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(Icons.add_box_outlined, color: Color(0xFFF59E0B)),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(context.tr('add_product'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                          ),
                          IconButton(
                            onPressed: () => Navigator.pop(context),
                            icon: const Icon(Icons.close),
                          ),
                        ],
                      ),
                    ),
                    // Content
                    Flexible(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            TextField(
                              controller: nameController,
                              decoration: InputDecoration(
                                labelText: '${context.tr('product_name')} *',
                                hintText: 'Product name',
                                filled: true,
                                fillColor: Colors.white.withValues(alpha: 0.05),
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1))),
                                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFF59E0B))),
                              ),
                            ),
                            const SizedBox(height: 16),
                            TextField(
                              controller: descriptionController,
                              decoration: InputDecoration(
                                labelText: context.tr('description'),
                                hintText: context.tr('product_desc_hint'),
                                filled: true,
                                fillColor: Colors.white.withValues(alpha: 0.05),
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1))),
                                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFF59E0B))),
                              ),
                              maxLines: 2,
                            ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: priceController,
                                    decoration: InputDecoration(
                                      labelText: '${context.tr('price')} *',
                                      hintText: 'e.g. 420',
                                      suffixText: 'KCC',
                                      filled: true,
                                      fillColor: Colors.white.withValues(alpha: 0.05),
                                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1))),
                                      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFF59E0B))),
                                    ),
                                    keyboardType: TextInputType.number,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: TextField(
                                    controller: inventoryController,
                                    decoration: InputDecoration(
                                      labelText: context.tr('inventory'),
                                      hintText: 'Stock count',
                                      filled: true,
                                      fillColor: Colors.white.withValues(alpha: 0.05),
                                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1))),
                                      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFF59E0B))),
                                    ),
                                    keyboardType: TextInputType.number,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            TextField(
                              controller: categoryController,
                              decoration: InputDecoration(
                                labelText: context.tr('category'),
                                hintText: 'e.g. Electronics, Fashion',
                                filled: true,
                                fillColor: Colors.white.withValues(alpha: 0.05),
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1))),
                                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFF59E0B))),
                              ),
                            ),
                            const SizedBox(height: 16),
                            DropdownButtonFormField<String>(
                              value: status,
                              decoration: InputDecoration(
                                labelText: context.tr('status'),
                                filled: true,
                                fillColor: Colors.white.withValues(alpha: 0.05),
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1))),
                                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFF59E0B))),
                              ),
                              dropdownColor: Theme.of(context).cardColor,
                              items: [
                                DropdownMenuItem(value: 'live', child: Text(context.tr('live'))),
                                DropdownMenuItem(value: 'hidden', child: Text(context.tr('hidden_status'))),
                                DropdownMenuItem(value: 'archived', child: Text(context.tr('archived_status'))),
                              ],
                              onChanged: (value) {
                                setDialogState(() {
                                  status = value ?? 'live';
                                });
                              },
                            ),
                            const SizedBox(height: 20),
                            // Image upload section
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.03),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
                              ),
                              child: Column(
                                children: [
                                  if (imageBytes != null) ...[
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: Image.memory(imageBytes!, height: 120, fit: BoxFit.cover),
                                    ),
                                    const SizedBox(height: 12),
                                  ],
                                  OutlinedButton.icon(
                                    onPressed: () async {
                        try {
                          debugPrint('Opening file picker...');
                          
                          // Create input element
                          final input = html.FileUploadInputElement();
                          input.accept = 'image/*';
                          input.click();
                          
                          debugPrint('Waiting for file selection...');
                          
                          // Wait for file to be selected
                          await input.onChange.first;
                          
                          if (input.files!.isEmpty) {
                            debugPrint('No file selected');
                            return;
                          }
                          
                          final file = input.files!.first;
                          debugPrint('Selected file: ${file.name}, size: ${file.size} bytes');
                          
                          // Read file as bytes
                          final reader = html.FileReader();
                          reader.readAsArrayBuffer(file);
                          
                          await reader.onLoadEnd.first;
                          
                          final bytes = reader.result as Uint8List?;
                          
                          if (bytes != null) {
                            debugPrint('File loaded successfully: ${bytes.length} bytes');
                            
                            // Check file size (max 5MB = 5242880 bytes)
                            const maxSize = 5 * 1024 * 1024; // 5MB
                            if (bytes.length > maxSize) {
                              debugPrint('ERROR: File too large: ${bytes.length} bytes (max: $maxSize bytes)');
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(context.tr('image_too_large').replaceAll('{size}', (bytes.length / 1024 / 1024).toStringAsFixed(1))),
                                    backgroundColor: Colors.orange,
                                    duration: const Duration(seconds: 5),
                                  ),
                                );
                              }
                              return;
                            }
                            
                            setDialogState(() {
                              imageBytes = bytes;
                              imageName = file.name;
                            });
                            debugPrint('Image set successfully');
                          } else {
                            debugPrint('ERROR: Failed to read file bytes');
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(context.tr('error_read_image'))),
                              );
                            }
                          }
                                      } catch (e) {
                                        debugPrint('ERROR picking file: $e');
                                        if (mounted) {
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(content: Text(context.tr('file_picker_error').replaceAll('{error}', e.toString()))),
                                          );
                                        }
                                      }
                                    },
                                    icon: Icon(
                                      imageBytes != null ? Icons.check_circle : Icons.cloud_upload_outlined,
                                      color: imageBytes != null ? Colors.green : null,
                                    ),
                                    label: Text(imageName ?? context.tr('upload_image')),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: Colors.white70,
                                      side: BorderSide(color: Colors.white.withValues(alpha: 0.2)),
                                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    // Footer
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        border: Border(top: BorderSide(color: Colors.white.withValues(alpha: 0.1))),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton(
                            onPressed: isUploading ? null : () => Navigator.pop(context),
                            child: Text(context.tr('cancel')),
                          ),
                          const SizedBox(width: 12),
                          ElevatedButton.icon(
                            onPressed: isUploading ? null : () async {
                              if (nameController.text.isEmpty || priceController.text.isEmpty) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(context.tr('fill_name_price'))),
                                );
                                return;
                              }
                              
                              setDialogState(() {
                                isUploading = true;
                              });
                              
                              try {
                                await ImageUploadService.createProductWithImage(
                                  name: nameController.text,
                                  category: categoryController.text.isEmpty ? 'General' : categoryController.text,
                                  price: priceController.text,
                                  inventory: int.tryParse(inventoryController.text) ?? 0,
                                  status: status,
                                  description: descriptionController.text.isEmpty ? null : descriptionController.text,
                                  imageBytes: imageBytes,
                                  imageName: imageName,
                                );
                                
                                if (context.mounted) {
                                  Navigator.pop(context);
                                }
                                
                                if (mounted) {
                                  ScaffoldMessenger.of(this.context).showSnackBar(
                                    SnackBar(content: Text(context.tr('product_create_success')), backgroundColor: Colors.green),
                                  );
                                  _loadData();
                                }
                              } catch (e) {
                                setDialogState(() {
                                  isUploading = false;
                                });
                                
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Error: ${e.toString().replaceAll('Exception: ', '')}'),
                                      backgroundColor: Colors.red,
                                    ),
                                  );
                                }
                              }
                            },
                            icon: isUploading
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                  )
                                : const Icon(Icons.check),
                            label: Text(isUploading ? context.tr('saving') : context.tr('save_product')),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFF59E0B),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _dispatchOrder(MallOrder order) async {
    final trackingController = TextEditingController();
    final result = await showDialog<String?>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.tr('dispatch_order')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('${context.tr('order_number')}: ${order.orderNumber ?? order.externalId}'),
            Text('${context.tr('customer')}: ${order.customerName ?? 'Unknown'}'),
            const SizedBox(height: 16),
            TextField(
              controller: trackingController,
              decoration: InputDecoration(
                labelText: '${context.tr('tracking_number')} (optional)',
                hintText: context.tr('tracking_number_hint'),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(context.tr('cancel'))),
          FilledButton(
            onPressed: () => Navigator.pop(context, trackingController.text),
            child: Text(context.tr('dispatch')),
          ),
        ],
      ),
    );

    if (result != null) {
      try {
        await AdminApi.instance.dispatchOrder(
          order.id, 
          trackingNumber: result.isNotEmpty ? result : null,
        );
        _loadData();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(context.tr('order_dispatched_success'))),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('${context.tr('error_dispatch')}: $e'), backgroundColor: Colors.red),
          );
        }
      }
    }
  }

  Future<void> _confirmOrder(MallOrder order) async {
    try {
      await AdminApi.instance.confirmOrder(order.id);
      _loadData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.tr('order_confirmed'))),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${context.tr('error_confirm_order')}: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _deliverOrder(MallOrder order) async {
    try {
      await AdminApi.instance.deliverOrder(order.id);
      _loadData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.tr('order_delivered'))),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${context.tr('error_mark_delivered')}: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Widget _buildCatalogSection(List<MallProduct> products, bool isMobile) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(context.tr('catalog'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            const SizedBox(width: AdminButtonConstants.spacing),
            AdminIconButton(
              icon: Icons.refresh,
              onPressed: _loadData,
              tooltip: context.tr('refresh'),
            ),
            const Spacer(),
            AdminSearchField(
              controller: _productSearchController,
              hintText: context.tr('search_catalog'),
              onChanged: (_) => setState(() {}),
              width: isMobile ? 130 : 200,
            ),
          ],
        ),
        const SizedBox(height: 16),
        isMobile
            ? SizedBox(
                height: 300,
                child: _ProductTable(products: products, selected: _selectedProduct, onSelect: _handleSelectProduct),
              )
            : Expanded(
                child: _ProductTable(products: products, selected: _selectedProduct, onSelect: _handleSelectProduct),
              ),
        if (_selectedProduct != null) ...[
          const SizedBox(height: 16),
          _ProductDetailCard(
            product: _selectedProduct!,
            onEdit: () => _showEditProductDialog(_selectedProduct!),
            onRemove: () => _confirmRemoveProduct(_selectedProduct!),
            onPauseToggle: () => _toggleProductStatus(_selectedProduct!),
          ),
        ],
      ],
    );
  }

  Widget _buildOrdersSection(List<MallOrder> orders, bool isMobile) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(context.tr('recent_orders'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            const Spacer(),
            AdminSearchField(
              controller: _orderSearchController,
              hintText: context.tr('search_orders'),
              onChanged: (_) => setState(() {}),
              width: isMobile ? 130 : 200,
            ),
          ],
        ),
        const SizedBox(height: 16),
        isMobile
            ? SizedBox(
                height: 300,
                child: _OrdersList(
                  orders: orders,
                  selected: _selectedOrder,
                  onSelect: _handleSelectOrder,
                ),
              )
            : Expanded(
                child: _OrdersList(
                  orders: orders,
                  selected: _selectedOrder,
                  onSelect: _handleSelectOrder,
                ),
              ),
        if (_selectedOrder != null) ...[
          const SizedBox(height: 16),
          _OrderDetailCard(order: _selectedOrder!),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    final productQuery = _productSearchController.text.toLowerCase();
    final orderQuery = _orderSearchController.text.toLowerCase();
    final products = _products
        .where((p) => p.name.toLowerCase().contains(productQuery) || p.category.toLowerCase().contains(productQuery))
        .toList();
    final orders = _orders
        .where((o) => o.externalId.toLowerCase().contains(orderQuery) || 
                      o.itemName.toLowerCase().contains(orderQuery) ||
                      (o.orderNumber?.toLowerCase().contains(orderQuery) ?? false) ||
                      (o.customerName?.toLowerCase().contains(orderQuery) ?? false))
        .toList();

    final isMobile = MediaQuery.of(context).size.width < 750;

    if (isMobile) {
      return SingleChildScrollView(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildMetricsSection(true),
            const SizedBox(height: 24),
            _buildCatalogSection(products, true),
            const SizedBox(height: 32),
            _buildOrdersSection(orders, true),
          ],
        ),
      );
    } else {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 100,
              child: _buildMetricsSection(false),
            ),
            const SizedBox(height: 24),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 3, child: _buildCatalogSection(products, false)),
                  const SizedBox(width: 24),
                  Expanded(flex: 2, child: _buildOrdersSection(orders, false)),
                ],
              ),
            ),
          ],
        ),
      );
    }
  }

  Widget _buildMetricsSection(bool isMobile) {
    final cards = [
      _MetricCard(
        title: context.tr('metric_total_orders'),
        value: _metrics['total_orders']?.toString() ?? '0',
        icon: Icons.shopping_cart_outlined,
        color: const Color(0xFF3B82F6),
      ),
      _MetricCard(
        title: context.tr('metric_total_volume'),
        value: '\$${_metrics['total_volume']?.toStringAsFixed(2) ?? '0.00'}',
        icon: Icons.attach_money_outlined,
        color: const Color(0xFF10B981),
      ),
      _MetricCard(
        title: context.tr('metric_deliveries'),
        value: _metrics['delivered_orders']?.toString() ?? '0',
        icon: Icons.local_shipping_outlined,
        color: const Color(0xFF8B5CF6),
      ),
      _MetricCard(
        title: context.tr('metric_pending'),
        value: _metrics['pending_orders']?.toString() ?? '0',
        icon: Icons.hourglass_empty_outlined,
        color: const Color(0xFFF59E0B),
      ),
    ];

    if (isMobile) {
      return Column(
        children: [
          Row(
            children: [
              Expanded(child: cards[0]),
              const SizedBox(width: 12),
              Expanded(child: cards[1]),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: cards[2]),
              const SizedBox(width: 12),
              Expanded(child: cards[3]),
            ],
          ),
        ],
      );
    }

    return Row(
      children: cards.expand((card) => [Expanded(child: card), const SizedBox(width: 16)]).toList()..removeLast(),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? Colors.white.withValues(alpha:  0.1) : Colors.grey.shade200,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13,
                    color: isDark ? Colors.white60 : Colors.grey.shade600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProductTable extends StatelessWidget {
  const _ProductTable({required this.products, required this.selected, required this.onSelect});

  final List<MallProduct> products;
  final MallProduct? selected;
  final ValueChanged<MallProduct> onSelect;

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'live':
      case 'active':
        return Colors.greenAccent;
      case 'low_stock':
      case 'low stock':
        return Colors.orangeAccent;
      case 'paused':
        return Colors.amber;
      case 'out_of_stock':
      case 'out of stock':
        return Colors.redAccent;
      case 'archived':
        return Colors.grey;
      default:
        return Colors.white70;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.tr('catalog'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          const SizedBox(height: 12),
          Expanded(
            child: Builder(
              builder: (context) {
                final isDark = Theme.of(context).brightness == Brightness.dark;
                return ListView.separated(
                  itemCount: products.length,
                  separatorBuilder: (context, index) => Divider(height: 1, color: isDark ? Colors.white12 : Colors.grey.shade200),
                  itemBuilder: (context, index) {
                    final product = products[index];
                    final color = _statusColor(product.status);
                    final isSelected = selected == product;
                    return ListTile(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      tileColor: isSelected 
                          ? (isDark ? Colors.white.withValues(alpha: 0.05) : Colors.blue.withValues(alpha: 0.05)) 
                          : null,
                      leading: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: isDark ? Colors.white10 : Colors.grey.shade200,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: product.imageUrl != null && product.imageUrl!.isNotEmpty
                            ? Image.network(
                                product.imageUrl!.startsWith('/storage/')
                                    ? '${ApiConfig.baseUrl.replaceAll('/api', '')}${product.imageUrl!}'
                                    : product.imageUrl!,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => Center(
                                  child: Text(
                                    product.name.substring(0, 1).toUpperCase(),
                                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                                  ),
                                ),
                              )
                            : Center(
                                child: Text(
                                  product.name.substring(0, 1).toUpperCase(),
                                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                                ),
                              ),
                      ),
                      title: Text(product.name),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${product.category} · ${product.inventory} ${context.tr('count')}'),
                          if (product.sku != null && product.sku!.isNotEmpty)
                            Text('${context.tr('sku_label')}: ${product.sku}', style: TextStyle(fontSize: 12, color: isDark ? Colors.white54 : AdminColors.lightTextSecondary)),
                          if (product.variantCount > 0)
                            Text('${product.variantCount} ${context.tr('variants_count')}', style: const TextStyle(fontSize: 12, color: AdminColors.primaryBlue)),
                        ],
                      ),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(product.price, style: const TextStyle(fontWeight: FontWeight.w600)),
                          const SizedBox(height: 4),
                          Text(product.status, style: TextStyle(color: color)),
                        ],
                      ),
                      onTap: () => onSelect(product),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ProductDetailCard extends StatelessWidget {
  const _ProductDetailCard({
    required this.product,
    required this.onEdit,
    required this.onRemove,
    required this.onPauseToggle,
  });

  final MallProduct product;
  final VoidCallback onEdit;
  final VoidCallback onRemove;
  final VoidCallback onPauseToggle;

  Color _statusColor(String status) {
    switch (status) {
      case 'active':
      case 'live':
        return Colors.greenAccent;
      case 'paused':
        return Colors.orangeAccent;
      case 'out_of_stock':
        return Colors.redAccent;
      case 'low_stock':
        return Colors.orangeAccent;
      default:
        return Colors.white70;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isPaused = product.status == 'paused';
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Product image or initials
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: isDark ? Colors.white10 : Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: product.imageUrl != null && product.imageUrl!.isNotEmpty
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.network(
                          product.imageUrl!.startsWith('/storage/') 
                              ? '${ApiConfig.baseUrl.replaceAll('/api', '')}${product.imageUrl!}'
                              : product.imageUrl!,
                          fit: BoxFit.cover,
                          width: 60,
                          height: 60,
                          errorBuilder: (_, __, ___) => Text(
                            product.name.substring(0, 2).toUpperCase(),
                            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                          ),
                        ),
                      )
                    : Text(
                        product.name.substring(0, 2).toUpperCase(),
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                      ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(product.name, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text('${product.category} · ${product.inventory} ${context.tr('count')}', style: TextStyle(color: isDark ? Colors.white70 : AdminColors.lightTextSecondary)),
                  ],
                ),
              ),
              Chip(
                label: Text(product.displayStatus),
                backgroundColor: _statusColor(product.status).withValues(alpha: 0.2),
                labelStyle: TextStyle(color: _statusColor(product.status)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text('${context.tr('price_label')} ${product.price}', style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 20),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              ElevatedButton.icon(onPressed: onEdit, icon: const Icon(Icons.edit_outlined), label: Text(context.tr('edit'))),
              OutlinedButton.icon(
                onPressed: onPauseToggle, 
                icon: Icon(isPaused ? Icons.play_arrow_outlined : Icons.pause_outlined), 
                label: Text(isPaused ? context.tr('activate') : context.tr('pause')),
              ),
              OutlinedButton.icon(
                onPressed: onRemove, 
                icon: const Icon(Icons.delete_outline, color: Colors.redAccent), 
                label: Text(context.tr('delete'), style: const TextStyle(color: Colors.redAccent)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _OrdersList extends StatelessWidget {
  const _OrdersList({
    required this.orders,
    required this.selected,
    required this.onSelect,
  });

  final List<MallOrder> orders;
  final MallOrder? selected;
  final ValueChanged<MallOrder> onSelect;

  Color _stateColor(String state, bool isDark) {
    switch (state) {
      case 'pending':
        return Colors.orangeAccent;
      case 'confirmed':
        return Colors.blueAccent;
      case 'dispatched':
        return Colors.purpleAccent;
      case 'delivered':
        return Colors.greenAccent;
      case 'cancelled':
        return Colors.redAccent;
      default:
        return isDark ? Colors.white70 : AdminColors.lightTextSecondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    if (orders.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(40),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.inbox_outlined, size: 48, color: isDark ? Colors.white24 : AdminColors.lightBorder),
              const SizedBox(height: 12),
              Text(context.tr('no_orders_yet'), style: TextStyle(color: isDark ? Colors.white54 : AdminColors.lightTextSecondary)),
            ],
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: ListView.builder(
        itemCount: orders.length,
        itemBuilder: (context, index) {
          final order = orders[index];
          final isSelected = selected?.id == order.id;
          return Card(
            color: isSelected 
                ? (isDark ? Colors.white.withValues(alpha: 0.08) : Colors.blue.withValues(alpha: 0.08))
                : (isDark ? Colors.white.withValues(alpha: 0.02) : Colors.white),
            elevation: isDark ? 0 : 1,
            child: ListTile(
              leading: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: isDark ? Colors.white10 : Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(8),
                ),
                clipBehavior: Clip.antiAlias,
                child: order.productImageUrl != null && order.productImageUrl!.isNotEmpty
                    ? Image.network(
                        order.productImageUrl!.startsWith('/storage/')
                            ? '${ApiConfig.baseUrl.replaceAll('/api', '')}${order.productImageUrl!}'
                            : order.productImageUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Center(
                          child: Text(
                            order.itemName.substring(0, 1).toUpperCase(),
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                        ),
                      )
                    : Center(
                        child: Text(
                          order.itemName.substring(0, 1).toUpperCase(),
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ),
              ),
              title: Row(
                children: [
                  Expanded(
                    child: Text(
                      order.orderNumber ?? order.externalId.substring(0, 8),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: _stateColor(order.state, isDark).withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      order.displayState,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: _stateColor(order.state, isDark),
                      ),
                    ),
                  ),
                ],
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${order.itemName} × ${order.quantity}'),
                  if (order.customerName != null)
                    Text(
                      '${order.customerName} (${order.customerHandle ?? 'N/A'})',
                      style: TextStyle(fontSize: 12, color: isDark ? Colors.white38 : AdminColors.lightTextSecondary),
                    ),
                ],
              ),
              trailing: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  // Show price breakdown if available
                  if (order.subtotalFiat != null) ...[
                    Text('\$${order.subtotalFiat!.toStringAsFixed(2)}', style: TextStyle(fontSize: 12, color: isDark ? Colors.white54 : AdminColors.lightTextSecondary)),
                    if (order.shippingFee != null && order.shippingFee! > 0)
                      Text('+\$${order.shippingFee!.toStringAsFixed(2)} ship', style: TextStyle(fontSize: 10, color: isDark ? Colors.white38 : AdminColors.lightTextSecondary)),
                  ],
                  Text(order.total, style: const TextStyle(fontWeight: FontWeight.w600)),
                  Text(
                    '${order.placedAt.day}/${order.placedAt.month} ${order.placedAt.hour}:${order.placedAt.minute.toString().padLeft(2, '0')}',
                    style: TextStyle(fontSize: 11, color: isDark ? Colors.white54 : AdminColors.lightTextSecondary),
                  ),
                ],
              ),
              onTap: () => onSelect(order),
            ),
          );
        },
      ),
    );
  }
}

class _OrderDetailCard extends StatelessWidget {
  const _OrderDetailCard({
    required this.order,
  });

  final MallOrder order;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Product image
              Container(
                width: 56,
                height: 56,
                margin: const EdgeInsets.only(right: 16),
                decoration: BoxDecoration(
                  color: isDark ? Colors.white10 : Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(12),
                ),
                clipBehavior: Clip.antiAlias,
                child: order.productImageUrl != null && order.productImageUrl!.isNotEmpty
                    ? Image.network(
                        order.productImageUrl!.startsWith('/storage/')
                            ? '${ApiConfig.baseUrl.replaceAll('/api', '')}${order.productImageUrl!}'
                            : order.productImageUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Center(
                          child: Text(
                            order.itemName.substring(0, 1).toUpperCase(),
                            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                          ),
                        ),
                      )
                    : Center(
                        child: Text(
                          order.itemName.substring(0, 1).toUpperCase(),
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                        ),
                      ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      order.orderNumber ?? order.externalId,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    Text('${order.itemName} × ${order.quantity}', style: TextStyle(color: isDark ? Colors.white70 : AdminColors.lightTextSecondary)),
                    Text('${context.tr('total_label')}: ${order.total}', style: const TextStyle(fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
              Chip(
                label: Text(order.displayState),
                backgroundColor: isDark ? Colors.white10 : Colors.grey.shade200,
              ),
            ],
          ),
          
          const SizedBox(height: 16),
          Divider(color: isDark ? Colors.white12 : Colors.grey.shade200),
          const SizedBox(height: 12),
          
          // Customer info
          if (order.customerName != null) ...[
            Text(context.tr('customer'), style: TextStyle(fontSize: 12, color: isDark ? Colors.white38 : AdminColors.lightTextSecondary)),
            Text('${order.customerName} (${order.customerHandle ?? 'N/A'})'),
            const SizedBox(height: 12),
            const SizedBox(height: 12),
          ],
          
          // Shipping info
          if (order.recipientName != null) ...[
            Text(context.tr('ship_to'), style: TextStyle(fontSize: 12, color: isDark ? Colors.white38 : AdminColors.lightTextSecondary)),
            Text(order.recipientName ?? ''),
            Text(order.recipientPhone ?? ''),
            Text('${order.shippingAddress ?? ''}, ${order.city ?? ''}, ${order.province ?? ''}'),
            const SizedBox(height: 12),
          ],
          
          // Tracking number
          if (order.trackingNumber != null) ...[
            Text(context.tr('tracking'), style: TextStyle(fontSize: 12, color: isDark ? Colors.white38 : AdminColors.lightTextSecondary)),
            Text(order.trackingNumber!, style: const TextStyle(fontFamily: 'monospace')),
          ],
        ],
      ),
    );
  }
}
