import 'package:flutter/material.dart';

import '../models/category.dart';
import '../models/discount.dart';
import '../models/product.dart';
import '../repositories/product_repository.dart';
import '../services/product_api_service.dart';
import '../services/token_storage_service.dart';
import '../theme/app_theme.dart';
import '../utils/price_formatter.dart';
import 'admin_login_screen.dart';

class AdminPanelScreen extends StatefulWidget {
  const AdminPanelScreen({super.key});

  @override
  State<AdminPanelScreen> createState() =>
      _AdminPanelScreenState();
}

class _AdminPanelScreenState extends State<AdminPanelScreen> {
  final ProductRepository _productRepository =
      ProductRepository();

  final TokenStorageService _tokenStorageService =
      TokenStorageService();

  List<Product> products = [];

  bool isLoading = true;
  bool isSyncing = false;

  int pendingCount = 0;

  String? loadError;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    if (mounted) {
      setState(() {
        isLoading = true;
        loadError = null;
      });
    }

    try {
      final loadedProducts =
          await _productRepository.getProducts();

      final pending =
          await _productRepository.getPendingCount();

      if (!mounted) {
        return;
      }

      setState(() {
        products = loadedProducts;
        pendingCount = pending;
        isLoading = false;
      });
    } on SessionExpiredException {
      await _handleExpiredSession();
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        isLoading = false;
        loadError = error
            .toString()
            .replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _showAddProductDialog() async {
    final nameController = TextEditingController();
    final descriptionController = TextEditingController();
    final priceController = TextEditingController();
    final discountController = TextEditingController();

    var category = 'Cake';
    var isFeatured = false;
    String? errorMessage;

    final product = await showDialog<Product>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Tambah Produk'),
              content: SingleChildScrollView(
                child: SizedBox(
                  width: 420,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(
                        controller: nameController,
                        decoration: const InputDecoration(
                          labelText: 'Nama Produk',
                          prefixIcon:
                              Icon(Icons.cake_outlined),
                        ),
                      ),

                      const SizedBox(height: 14),

                      TextField(
                        controller: descriptionController,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Deskripsi',
                          prefixIcon:
                              Icon(Icons.description_outlined),
                        ),
                      ),

                      const SizedBox(height: 14),

                      TextField(
                        controller: priceController,
                        keyboardType:
                            const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Harga',
                          prefixIcon:
                              Icon(Icons.payments_outlined),
                        ),
                      ),

                      const SizedBox(height: 14),

                      DropdownButtonFormField<String>(
                        initialValue: category,
                        decoration: const InputDecoration(
                          labelText: 'Kategori',
                          prefixIcon:
                              Icon(Icons.category_outlined),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'Cake',
                            child: Text('Cake'),
                          ),
                          DropdownMenuItem(
                            value: 'Dessert',
                            child: Text('Dessert'),
                          ),
                        ],
                        onChanged: (value) {
                          if (value != null) {
                            setDialogState(() {
                              category = value;
                            });
                          }
                        },
                      ),

                      const SizedBox(height: 14),

                      TextField(
                        controller: discountController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText:
                              'Diskon (%) - opsional',
                          prefixIcon:
                              Icon(Icons.local_offer_outlined),
                        ),
                      ),

                      const SizedBox(height: 8),

                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title:
                            const Text('Produk Unggulan'),
                        value: isFeatured,
                        onChanged: (value) {
                          setDialogState(() {
                            isFeatured = value;
                          });
                        },
                      ),

                      if (errorMessage != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          errorMessage!,
                          style: const TextStyle(
                            color: Colors.red,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                  },
                  child: const Text('Batal'),
                ),
                FilledButton(
                  onPressed: () {
                    final name =
                        nameController.text.trim();

                    final description =
                        descriptionController.text.trim();

                    final price = double.tryParse(
                      priceController.text.trim(),
                    );

                    final discountText =
                        discountController.text.trim();

                    final discountPercent =
                        discountText.isEmpty
                            ? null
                            : int.tryParse(discountText);

                    if (name.isEmpty ||
                        price == null ||
                        price < 0) {
                      setDialogState(() {
                        errorMessage =
                            'Nama dan harga produk wajib diisi dengan benar.';
                      });
                      return;
                    }

                    if (discountText.isNotEmpty &&
                        (discountPercent == null ||
                            discountPercent < 0 ||
                            discountPercent > 100)) {
                      setDialogState(() {
                        errorMessage =
                            'Diskon harus berada pada rentang 0–100.';
                      });
                      return;
                    }

                    final discount =
                        discountPercent != null &&
                                discountPercent > 0
                            ? Discount(
                                id: 0,
                                title: 'Promo',
                                description:
                                    'Promo produk',
                                percent:
                                    discountPercent,
                                bannerImage: '',
                                startDate:
                                    DateTime.now(),
                                endDate:
                                    DateTime.now().add(
                                  const Duration(
                                    days: 365,
                                  ),
                                ),
                                status: 'active',
                              )
                            : null;

                    final newProduct = Product(
                      id: 0,
                      name: name,
                      slug: '',
                      description: description,
                      price: price,
                      image: '',
                      isFeatured: isFeatured,
                      category: Category(
                        id: 0,
                        name: category,
                      ),
                      discount: discount,
                    );

                    Navigator.pop(
                      dialogContext,
                      newProduct,
                    );
                  },
                  child: const Text('Simpan'),
                ),
              ],
            );
          },
        );
      },
    );

    if (product == null) {
      return;
    }

    await _createProduct(product);
  }

  Future<void> _createProduct(
    Product product,
  ) async {
    try {
      final beforePending =
          await _productRepository.getPendingCount();

      final createdProduct =
          await _productRepository.createProduct(
        product,
      );

      final afterPending =
          await _productRepository.getPendingCount();

      await _loadData();

      if (!mounted) {
        return;
      }

      if (createdProduct.id < 0 ||
          afterPending > beforePending) {
        _showMessage(
          'Produk disimpan di perangkat. '
          'Perubahan akan dikirim saat koneksi tersedia.',
        );
      } else {
        _showMessage(
          'Produk berhasil ditambahkan ke server.',
        );
      }
    } on SessionExpiredException {
      await _handleExpiredSession();
    } on ApiValidationException catch (error) {
      _showMessage(
        'Data ditolak server: ${error.message}',
      );
    } on ApiServerException catch (error) {
      _showMessage(error.message);
    } catch (error) {
      _showMessage(
        error
            .toString()
            .replaceFirst('Exception: ', ''),
      );
    }
  }

  Future<void> _confirmDelete(
    Product product,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Hapus Produk'),
          content: Text(
            'Yakin ingin menghapus ${product.name}?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  false,
                );
              },
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  true,
                );
              },
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) {
      return;
    }

    await _deleteProduct(product);
  }

  Future<void> _deleteProduct(
    Product product,
  ) async {
    try {
      final beforePending =
          await _productRepository.getPendingCount();

      await _productRepository.deleteProduct(
        product,
      );

      final afterPending =
          await _productRepository.getPendingCount();

      await _loadData();

      if (!mounted) {
        return;
      }

      if (product.id < 0) {
        _showMessage(
          'Produk lokal berhasil dihapus.',
        );
      } else if (afterPending > beforePending) {
        _showMessage(
          'Produk dihapus dari perangkat. '
          'Penghapusan akan dikirim saat koneksi tersedia.',
        );
      } else {
        _showMessage(
          'Produk berhasil dihapus dari server.',
        );
      }
    } on SessionExpiredException {
      await _handleExpiredSession();
    } on ApiValidationException catch (error) {
      _showMessage(
        'Permintaan ditolak server: ${error.message}',
      );
    } on ApiServerException catch (error) {
      _showMessage(error.message);
    } catch (error) {
      _showMessage(
        error
            .toString()
            .replaceFirst('Exception: ', ''),
      );
    }
  }

  Future<void> _syncPending() async {
    if (isSyncing) {
      return;
    }

    setState(() {
      isSyncing = true;
    });

    try {
      final synced =
          await _productRepository
              .syncPendingOperations();

      final remaining =
          await _productRepository.getPendingCount();

      await _loadData();

      if (!mounted) {
        return;
      }

      if (synced > 0) {
        _showMessage(
          '$synced perubahan berhasil disinkronkan.',
        );
      } else if (remaining > 0) {
        _showMessage(
          'Sinkronisasi belum berhasil. '
          'Perubahan tetap tersimpan di perangkat.',
        );
      } else {
        _showMessage(
          'Tidak ada perubahan yang perlu disinkronkan.',
        );
      }
    } on SessionExpiredException {
      await _handleExpiredSession();
    } on ApiValidationException catch (error) {
      _showMessage(
        'Data ditolak server: ${error.message}',
      );
    } catch (error) {
      _showMessage(
        error
            .toString()
            .replaceFirst('Exception: ', ''),
      );
    } finally {
      if (mounted) {
        setState(() {
          isSyncing = false;
        });
      }
    }
  }

  Future<void> _logout() async {
    await _tokenStorageService.deleteToken();

    if (!mounted) {
      return;
    }

    Navigator.popUntil(
      context,
      (route) => route.isFirst,
    );

    _showMessage(
      'Anda telah keluar dari akun admin.',
    );
  }

  Future<void> _handleExpiredSession() async {
    await _tokenStorageService.deleteToken();

    if (!mounted) {
      return;
    }

    _showMessage(
      'Sesi telah berakhir. Silakan login kembali.',
    );

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (context) =>
            const AdminLoginScreen(),
      ),
      (route) => route.isFirst,
    );
  }

  void _showMessage(
    String message,
  ) {
    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final promoProducts = products
        .where(
          (product) => product.discount != null,
        )
        .toList();

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Admin Panel'),
        actions: [
          IconButton(
            tooltip: 'Sinkronkan',
            onPressed:
                isSyncing ? null : _syncPending,
            icon: isSyncing
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                    ),
                  )
                : const Icon(
                    Icons.sync,
                  ),
          ),
          IconButton(
            tooltip: 'Keluar',
            onPressed: _logout,
            icon: const Icon(
              Icons.logout,
            ),
          ),
        ],
      ),
      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : loadError != null &&
                  products.isEmpty
              ? _ErrorState(
                  message: loadError!,
                  onRetry: _loadData,
                )
              : RefreshIndicator(
                  onRefresh: _loadData,
                  child: SingleChildScrollView(
                    physics:
                        const AlwaysScrollableScrollPhysics(),
                    padding:
                        const EdgeInsets.all(16),
                    child: Center(
                      child: ConstrainedBox(
                        constraints:
                            const BoxConstraints(
                          maxWidth: 1100,
                        ),
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Dashboard Admin',
                              style: TextStyle(
                                fontSize: 28,
                                fontWeight:
                                    FontWeight.bold,
                                color:
                                    AppTheme.darkBrown,
                              ),
                            ),

                            const SizedBox(height: 6),

                            Text(
                              'Kelola produk melalui REST API dan penyimpanan lokal.',
                              style: TextStyle(
                                color:
                                    Colors.grey.shade700,
                              ),
                            ),

                            const SizedBox(height: 20),

                            ElevatedButton.icon(
                              onPressed:
                                  _showAddProductDialog,
                              icon: const Icon(
                                Icons.add,
                              ),
                              label: const Text(
                                'Tambah Produk',
                              ),
                            ),

                            const SizedBox(height: 24),

                            LayoutBuilder(
                              builder:
                                  (
                                    context,
                                    constraints,
                                  ) {
                                final wide =
                                    constraints
                                            .maxWidth >=
                                        800;

                                final cards = [
                                  _SummaryCard(
                                    title:
                                        'Total Produk',
                                    value: products
                                        .length
                                        .toString(),
                                    icon:
                                        Icons.cake_outlined,
                                  ),
                                  _SummaryCard(
                                    title:
                                        'Produk Promo',
                                    value:
                                        promoProducts
                                            .length
                                            .toString(),
                                    icon: Icons
                                        .local_offer_outlined,
                                  ),
                                  _SummaryCard(
                                    title:
                                        'Pending Sync',
                                    value: pendingCount
                                        .toString(),
                                    icon:
                                        Icons.sync_outlined,
                                  ),
                                ];

                                if (wide) {
                                  return Row(
                                    children: [
                                      Expanded(
                                        child:
                                            cards[0],
                                      ),
                                      const SizedBox(
                                        width: 12,
                                      ),
                                      Expanded(
                                        child:
                                            cards[1],
                                      ),
                                      const SizedBox(
                                        width: 12,
                                      ),
                                      Expanded(
                                        child:
                                            cards[2],
                                      ),
                                    ],
                                  );
                                }

                                return Column(
                                  children: [
                                    cards[0],
                                    const SizedBox(
                                      height: 12,
                                    ),
                                    cards[1],
                                    const SizedBox(
                                      height: 12,
                                    ),
                                    cards[2],
                                  ],
                                );
                              },
                            ),

                            const SizedBox(height: 32),

                            const Text(
                              'Kelola Produk',
                              style: TextStyle(
                                fontSize: 21,
                                fontWeight:
                                    FontWeight.bold,
                                color:
                                    AppTheme.darkBrown,
                              ),
                            ),

                            const SizedBox(height: 12),

                            if (products.isEmpty)
                              const _EmptyState(
                                icon: Icons
                                    .inventory_2_outlined,
                                text:
                                    'Belum ada produk.',
                              )
                            else
                              ...products.map(
                                (product) =>
                                    Padding(
                                  padding:
                                      const EdgeInsets.only(
                                    bottom: 12,
                                  ),
                                  child: Card(
                                    child: ListTile(
                                      contentPadding:
                                          const EdgeInsets.all(
                                        12,
                                      ),
                                      leading:
                                          Container(
                                        width: 52,
                                        height: 52,
                                        decoration:
                                            BoxDecoration(
                                          color: AppTheme
                                              .softCream,
                                          borderRadius:
                                              BorderRadius
                                                  .circular(
                                            12,
                                          ),
                                        ),
                                        child:
                                            const Icon(
                                          Icons
                                              .cake_outlined,
                                          color:
                                              AppTheme
                                                  .brown,
                                        ),
                                      ),
                                      title: Text(
                                        product.name,
                                        style:
                                            const TextStyle(
                                          fontWeight:
                                              FontWeight
                                                  .bold,
                                        ),
                                      ),
                                      subtitle:
                                          Padding(
                                        padding:
                                            const EdgeInsets
                                                .only(
                                          top: 4,
                                        ),
                                        child: Text(
                                          '${product.category.name} • '
                                          '${formatPrice(product.finalPrice)}'
                                          '${product.id < 0 ? ' • Pending' : ''}',
                                        ),
                                      ),
                                      trailing:
                                          IconButton(
                                        tooltip:
                                            'Hapus produk',
                                        onPressed: () {
                                          _confirmDelete(
                                            product,
                                          );
                                        },
                                        icon:
                                            const Icon(
                                          Icons
                                              .delete_outline,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),

                            const SizedBox(height: 24),

                            const Text(
                              'Promo Aktif',
                              style: TextStyle(
                                fontSize: 21,
                                fontWeight:
                                    FontWeight.bold,
                                color:
                                    AppTheme.darkBrown,
                              ),
                            ),

                            const SizedBox(height: 12),

                            if (promoProducts.isEmpty)
                              const _EmptyState(
                                icon: Icons
                                    .local_offer_outlined,
                                text:
                                    'Belum ada produk promo.',
                              )
                            else
                              ...promoProducts.map(
                                (product) =>
                                    Padding(
                                  padding:
                                      const EdgeInsets.only(
                                    bottom: 12,
                                  ),
                                  child: Card(
                                    child: ListTile(
                                      contentPadding:
                                          const EdgeInsets.all(
                                        12,
                                      ),
                                      leading:
                                          Container(
                                        width: 52,
                                        height: 52,
                                        decoration:
                                            BoxDecoration(
                                          color: AppTheme
                                              .softCream,
                                          borderRadius:
                                              BorderRadius
                                                  .circular(
                                            12,
                                          ),
                                        ),
                                        child:
                                            const Icon(
                                          Icons
                                              .local_offer_outlined,
                                          color:
                                              AppTheme
                                                  .brown,
                                        ),
                                      ),
                                      title: Text(
                                        product.name,
                                        style:
                                            const TextStyle(
                                          fontWeight:
                                              FontWeight
                                                  .bold,
                                        ),
                                      ),
                                      subtitle: Text(
                                        'Diskon ${product.discount!.percent}%',
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;

  const _SummaryCard({
    required this.title,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                color: AppTheme.softCream,
                borderRadius:
                    BorderRadius.circular(14),
              ),
              child: Icon(
                icon,
                color: AppTheme.brown,
              ),
            ),

            const SizedBox(width: 16),

            Expanded(
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.darkBrown,
                    ),
                  ),
                  Text(
                    title,
                    style: TextStyle(
                      color: Colors.grey.shade700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String text;

  const _EmptyState({
    required this.icon,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Row(
          children: [
            Icon(
              icon,
              color: AppTheme.brown,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(text),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String message;
  final Future<void> Function() onRetry;

  const _ErrorState({
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline,
              size: 60,
              color: AppTheme.brown,
            ),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(
                Icons.refresh,
              ),
              label: const Text(
                'Coba Lagi',
              ),
            ),
          ],
        ),
      ),
    );
  }
}