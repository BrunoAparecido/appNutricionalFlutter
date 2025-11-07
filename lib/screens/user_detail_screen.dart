import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../database/database.dart';
import 'package:nutricao_application/helpers/cached_image_widget.dart';

class UserDetailScreen extends StatefulWidget {
  final User user;

  const UserDetailScreen({super.key, required this.user});

  @override
  State<UserDetailScreen> createState() => _UserDetailScreenState();
}

class _UserDetailScreenState extends State<UserDetailScreen> {
  List<Menu> _userMenus = [];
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
    
    // Pegar usuário logado
    final session = await database.getCurrentSession();
    _currentUserId = session?.userId;

    if (_currentUserId == null) return;

    // Buscar cardápios do usuário visíveis para o usuário logado
    final menus = await database.getUserMenusVisibleTo(
      widget.user.id,
      _currentUserId!,
    );

    // Carregar alimentos de cada cardápio
    for (var menu in menus) {
      final menuWithFoods = await database.getMenuWithFoods(menu.id);
      _menusWithFoods[menu.id] = menuWithFoods;
    }

    setState(() {
      _userMenus = menus;
      _isLoading = false;
    });
  }

  int _calculateAge(DateTime birthDate) {
    final now = DateTime.now();
    int age = now.year - birthDate.year;
    if (now.month < birthDate.month ||
        (now.month == birthDate.month && now.day < birthDate.day)) {
      age--;
    }
    return age;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.user.name),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              child: Column(
                children: [
                  // Header com foto e informações do usuário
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
                          imagePath: widget.user.photo,
                          size: 120,
                          isCircular: true,
                          defaultIcon: Icons.person,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          widget.user.name,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${_calculateAge(widget.user.birthDate)} anos',
                          style: const TextStyle(
                            fontSize: 18,
                            color: Colors.white70,
                          ),
                        ),
                        Text(
                          '${widget.user.birthDate.day.toString().padLeft(2, '0')}/'
                          '${widget.user.birthDate.month.toString().padLeft(2, '0')}/'
                          '${widget.user.birthDate.year}',
                          style: const TextStyle(
                            fontSize: 16,
                            color: Colors.white60,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Lista de cardápios
                  if (_userMenus.isEmpty)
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
                            'Este usuário ainda não criou\nnenhum cardápio',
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
                            'Cardápios (${_userMenus.length})',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 12),
                          ...List.generate(_userMenus.length, (index) {
                            final menu = _userMenus[index];
                            final foods = _menusWithFoods[menu.id] ?? {};
                            final totalItems = (foods['café']?.length ?? 0) +
                                (foods['almoço']?.length ?? 0) +
                                (foods['janta']?.length ?? 0);

                            return Card(
                              elevation: 2,
                              margin: const EdgeInsets.only(bottom: 12),
                              child: ExpansionTile(
                                leading: Icon(
                                  menu.isPublic ? Icons.public : Icons.lock,
                                  color: menu.isPublic
                                      ? Colors.green
                                      : Colors.orange,
                                ),
                                title: Text(
                                  menu.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                subtitle: Text(
                                  '$totalItems itens • '
                                  '${menu.isPublic ? 'Público' : 'Privado'} • '
                                  '${menu.createdAt.day.toString().padLeft(2, '0')}/'
                                  '${menu.createdAt.month.toString().padLeft(2, '0')}/'
                                  '${menu.createdAt.year}',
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
                child: Text('• ${food.name}'),
              ),
            ),
        ],
      ),
    );
  }
}