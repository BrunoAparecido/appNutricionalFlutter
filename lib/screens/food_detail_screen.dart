import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../database/database.dart';
import 'package:nutricao_application/helpers/cached_image_widget.dart';

class FoodDetailScreen extends StatefulWidget {
  final Food food;

  const FoodDetailScreen({super.key, required this.food});

  @override
  State<FoodDetailScreen> createState() => _FoodDetailScreenState();
}

class _FoodDetailScreenState extends State<FoodDetailScreen> {
  List<Menu> _menusWithFood = [];
  Map<int, User> _menuOwners = {};
  Map<int, Map<String, List<Food>>> _menusWithFoods = {};
  bool _isLoading = true;
  int? _currentUserId;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final database = Provider.of<AppDatabase>(context, listen: false);

    final session = await database.getCurrentSession();
    _currentUserId = session?.userId;

    if (_currentUserId == null) return;

    final menus = await database.getMenusWithFood(
      widget.food.id,
      _currentUserId!,
    );

    for (var menu in menus) {
      final user = await database.getUserById(menu.userId);
      if (user != null) {
        _menuOwners[menu.userId] = user;
      }

      final menuWithFoods = await database.getMenuWithFoods(menu.id);
      _menusWithFoods[menu.id] = menuWithFoods;
    }

    setState(() {
      _menusWithFood = menus;
      _isLoading = false;
    });
  }

  String _getCategoryDisplay(String category) {
    switch (category.toLowerCase()) {
      case 'café':
        return 'Café da Manhã';
      case 'almoço':
        return 'Almoço';
      case 'janta':
        return 'Janta';
      default:
        return category;
    }
  }

  String _getTypeDisplay(String type) {
    final types = {
      'bebida': 'Bebida',
      'proteína': 'Proteína',
      'carboidrato': 'Carboidrato',
      'fruta': 'Fruta',
      'grão': 'Grão',
    };
    return types[type.toLowerCase()] ?? type;
  }

  Color _getCategoryColor(String category) {
    switch (category.toLowerCase()) {
      case 'café':
        return Colors.orange;
      case 'almoço':
        return Colors.green;
      case 'janta':
        return Colors.indigo;
      default:
        return Colors.blue;
    }
  }

  Color _getTypeColor(String type) {
    switch (type.toLowerCase()) {
      case 'bebida':
        return Colors.cyan;
      case 'proteína':
        return Colors.red;
      case 'carboidrato':
        return Colors.amber;
      case 'fruta':
        return Colors.pink;
      case 'grão':
        return Colors.brown;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.food.name),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Theme.of(context).primaryColor,
                          Theme.of(context).primaryColor.withOpacity(0.7),
                        ],
                      ),
                    ),
                    child: Column(
                      children: [
                        CachedImageWidget(
                          imagePath: widget.food.photo,
                          size: 120,
                          isCircular: false,
                          defaultIcon: Icons.fastfood,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          widget.food.name,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          alignment: WrapAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.category,
                                    size: 18,
                                    color: _getCategoryColor(widget.food.category),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    _getCategoryDisplay(widget.food.category),
                                    style: TextStyle(
                                      color: _getCategoryColor(widget.food.category),
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.local_dining,
                                    size: 18,
                                    color: _getTypeColor(widget.food.type),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    _getTypeDisplay(widget.food.type),
                                    style: TextStyle(
                                      color: _getTypeColor(widget.food.type),
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (_menusWithFood.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.restaurant_menu_outlined,
                            size: 80,
                            color: Colors.grey,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Alimento não cadastrado em\nnenhum cardápio',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 18,
                              color: Colors.grey[600],
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Presente em ${_menusWithFood.length} cardápio(s)',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 12),
                          ...List.generate(_menusWithFood.length, (index) {
                            final menu = _menusWithFood[index];
                            final owner = _menuOwners[menu.userId];
                            final foods = _menusWithFoods[menu.id] ?? {};
                            final totalItems = (foods['café']?.length ?? 0) +
                                (foods['almoço']?.length ?? 0) +
                                (foods['janta']?.length ?? 0);

                            return Card(
                              elevation: 2,
                              margin: const EdgeInsets.only(bottom: 12),
                              child: ExpansionTile(
                                leading: CircleAvatar(
                                  backgroundColor: Theme.of(context).primaryColor,
                                  child: owner?.photo != null
                                      ? ClipOval(
                                          child: CachedImageWidget(
                                            imagePath: owner!.photo,
                                            size: 40,
                                            isCircular: false,
                                            defaultIcon: Icons.person,
                                          ),
                                        )
                                      : const Icon(
                                          Icons.person,
                                          color: Colors.white,
                                        ),
                                ),
                                title: Text(
                                  menu.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                subtitle: Text(
                                  '${owner?.name ?? 'Desconhecido'} • '
                                  '$totalItems itens • '
                                  '${menu.isPublic ? 'Público' : 'Privado'}',
                                ),
                                children: [
                                  _buildMealSection(
                                    'Café da Manhã',
                                    foods['café'] ?? [],
                                    Icons.free_breakfast,
                                    Colors.orange,
                                  ),
                                  const Divider(),
                                  _buildMealSection(
                                    'Almoço',
                                    foods['almoço'] ?? [],
                                    Icons.lunch_dining,
                                    Colors.green,
                                  ),
                                  const Divider(),
                                  _buildMealSection(
                                    'Janta',
                                    foods['janta'] ?? [],
                                    Icons.dinner_dining,
                                    Colors.indigo,
                                  ),
                                ],
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                ],
              ),
            ),
    );
  }

  Widget _buildMealSection(
    String title,
    List<Food> foods,
    IconData icon,
    Color color,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (foods.isEmpty)
            const Text('Nenhum item', style: TextStyle(color: Colors.grey))
          else
            ...foods.map(
              (food) => Padding(
                padding: const EdgeInsets.only(left: 28, top: 4),
                child: Row(
                  children: [
                    Text('• ${food.name}'),
                    if (food.id == widget.food.id)
                      Container(
                        margin: const EdgeInsets.only(left: 8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: color.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: color, width: 1),
                        ),
                        child: Text(
                          'Este',
                          style: TextStyle(
                            fontSize: 10,
                            color: color,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}