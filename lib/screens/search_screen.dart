import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../database/database.dart';
import 'package:nutricao_application/helpers/cached_image_widget.dart';
import 'user_detail_screen.dart';
import 'food_detail_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Consultar Itens'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.person), text: 'Usuários'),
            Tab(icon: Icon(Icons.fastfood), text: 'Alimentos'),
            Tab(icon: Icon(Icons.restaurant), text: 'Cardápios'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: const [_SearchUserTab(), _SearchFoodTab(), _SearchMenuTab()],
      ),
    );
  }
}

class _SearchUserTab extends StatefulWidget {
  const _SearchUserTab();

  @override
  State<_SearchUserTab> createState() => _SearchUserTabState();
}

class _SearchUserTabState extends State<_SearchUserTab> {
  final _searchController = TextEditingController();
  List<User> _allUsers = [];
  List<User> _filteredUsers = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadUsers();
    _searchController.addListener(_filterUsers);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadUsers() async {
    final database = Provider.of<AppDatabase>(context, listen: false);
    final users = await database.getAllUsers();

    setState(() {
      _allUsers = users;
      _filteredUsers = users;
      _isLoading = false;
    });
  }

  void _filterUsers() {
    final query = _searchController.text.toLowerCase().trim();

    setState(() {
      if (query.isEmpty) {
        _filteredUsers = _allUsers;
      } else {
        _filteredUsers = _allUsers
            .where((user) => user.name.toLowerCase().contains(query))
            .toList();
      }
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
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            controller: _searchController,
            decoration: InputDecoration(
              labelText: 'Buscar usuário',
              prefixIcon: const Icon(Icons.search),
              border: const OutlineInputBorder(),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _searchController.clear();
                      },
                    )
                  : null,
            ),
          ),
        ),
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _filteredUsers.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.person_off,
                            size: 64,
                            color: Colors.grey,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            _searchController.text.isEmpty
                                ? 'Nenhum usuário cadastrado'
                                : 'Nenhum usuário encontrado',
                            style: const TextStyle(
                              fontSize: 18,
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: _filteredUsers.length,
                      itemBuilder: (context, index) {
                        final user = _filteredUsers[index];
                        return Card(
                          elevation: 2,
                          margin: const EdgeInsets.only(bottom: 12),
                          child: ListTile(
                            leading: CachedImageWidget(
                              imagePath: user.photo,
                              size: 50,
                              isCircular: true,
                              defaultIcon: Icons.person,
                            ),
                            title: Text(
                              user.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            subtitle: Text(
                              '${_calculateAge(user.birthDate)} anos • '
                              '${user.birthDate.day.toString().padLeft(2, '0')}/'
                              '${user.birthDate.month.toString().padLeft(2, '0')}/'
                              '${user.birthDate.year}',
                            ),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => UserDetailScreen(user: user),
                                ),
                              );
                            },
                          ),
                        );
                      },
                    ),
        ),
      ],
    );
  }
}

class _SearchFoodTab extends StatefulWidget {
  const _SearchFoodTab();

  @override
  State<_SearchFoodTab> createState() => _SearchFoodTabState();
}

class _SearchFoodTabState extends State<_SearchFoodTab> {
  final _searchController = TextEditingController();
  List<Food> _allFoods = [];
  List<Food> _filteredFoods = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadFoods();
    _searchController.addListener(_filterFoods);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadFoods() async {
    final database = Provider.of<AppDatabase>(context, listen: false);
    final foods = await database.getAllFoods();

    setState(() {
      _allFoods = foods;
      _filteredFoods = foods;
      _isLoading = false;
    });
  }

  void _filterFoods() {
    final query = _searchController.text.toLowerCase().trim();

    setState(() {
      if (query.isEmpty) {
        _filteredFoods = _allFoods;
      } else {
        _filteredFoods = _allFoods
            .where((food) =>
                food.name.toLowerCase().contains(query) ||
                food.category.toLowerCase().contains(query) ||
                food.type.toLowerCase().contains(query))
            .toList();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            controller: _searchController,
            decoration: InputDecoration(
              labelText: 'Buscar alimento',
              prefixIcon: const Icon(Icons.search),
              border: const OutlineInputBorder(),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _searchController.clear();
                      },
                    )
                  : null,
            ),
          ),
        ),
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _filteredFoods.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.fastfood_outlined,
                            size: 64,
                            color: Colors.grey,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            _searchController.text.isEmpty
                                ? 'Nenhum alimento cadastrado'
                                : 'Nenhum alimento encontrado',
                            style: const TextStyle(
                              fontSize: 18,
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: _filteredFoods.length,
                      itemBuilder: (context, index) {
                        final food = _filteredFoods[index];
                        return Card(
                          elevation: 2,
                          margin: const EdgeInsets.only(bottom: 12),
                          child: ListTile(
                            leading: CachedImageWidget(
                              imagePath: food.photo,
                              size: 50,
                              isCircular: false,
                              defaultIcon: Icons.fastfood,
                            ),
                            title: Text(
                              food.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            subtitle: Text(
                              '${food.category.toUpperCase()} • ${food.type.toUpperCase()}',
                            ),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => FoodDetailScreen(food: food),
                                ),
                              );
                            },
                          ),
                        );
                      },
                    ),
        ),
      ],
    );
  }
}

class _SearchMenuTab extends StatefulWidget {
  const _SearchMenuTab();

  @override
  State<_SearchMenuTab> createState() => _SearchMenuTabState();
}

class _SearchMenuTabState extends State<_SearchMenuTab> {
  final _searchController = TextEditingController();
  List<Menu> _allMenus = [];
  List<Menu> _filteredMenus = [];
  Map<int, User> _users = {};
  Map<int, Map<String, List<Food>>> _menusWithFoods = {};
  bool _isLoading = true;
  int? _currentUserId;

  @override
  void initState() {
    super.initState();
    _loadMenus();
    _searchController.addListener(_filterMenus);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadMenus() async {
    final database = Provider.of<AppDatabase>(context, listen: false);
    
    // Pegar usuário logado
    final session = await database.getCurrentSession();
    _currentUserId = session?.userId;

    if (_currentUserId == null) {
      setState(() => _isLoading = false);
      return;
    }

    // Buscar apenas cardápios visíveis para o usuário
    final menus = await database.getVisibleMenusForUser(_currentUserId!);

    for (var menu in menus) {
      final user = await database.getUserById(menu.userId);
      if (user != null) {
        _users[menu.userId] = user;
      }

      final menuWithFoods = await database.getMenuWithFoods(menu.id);
      _menusWithFoods[menu.id] = menuWithFoods;
    }

    setState(() {
      _allMenus = menus;
      _filteredMenus = menus;
      _isLoading = false;
    });
  }

  void _filterMenus() {
    final query = _searchController.text.toLowerCase().trim();

    setState(() {
      if (query.isEmpty) {
        _filteredMenus = _allMenus;
      } else {
        _filteredMenus = _allMenus.where((menu) {
          final user = _users[menu.userId];
          final userName = user?.name.toLowerCase() ?? '';
          final menuName = menu.name.toLowerCase();
          return userName.contains(query) || menuName.contains(query);
        }).toList();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            controller: _searchController,
            decoration: InputDecoration(
              labelText: 'Buscar cardápio ou usuário',
              prefixIcon: const Icon(Icons.search),
              border: const OutlineInputBorder(),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _searchController.clear();
                      },
                    )
                  : null,
            ),
          ),
        ),
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _filteredMenus.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.restaurant_menu_outlined,
                            size: 64,
                            color: Colors.grey,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            _searchController.text.isEmpty
                                ? 'Nenhum cardápio disponível'
                                : 'Nenhum cardápio encontrado',
                            style: const TextStyle(
                              fontSize: 18,
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: _filteredMenus.length,
                      itemBuilder: (context, index) {
                        final menu = _filteredMenus[index];
                        final user = _users[menu.userId];
                        final foods = _menusWithFoods[menu.id] ?? {};

                        final totalItems = (foods['café']?.length ?? 0) +
                            (foods['almoço']?.length ?? 0) +
                            (foods['janta']?.length ?? 0);

                        final isOwner = menu.userId == _currentUserId;

                        return Card(
                          elevation: 2,
                          margin: const EdgeInsets.only(bottom: 12),
                          child: ExpansionTile(
                            leading: Icon(
                              menu.isPublic ? Icons.public : Icons.lock,
                              color: menu.isPublic ? Colors.green : Colors.orange,
                            ),
                            title: Text(
                              menu.name.isNotEmpty
                                  ? menu.name
                                  : 'Cardápio de ${user?.name ?? 'Desconhecido'}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            subtitle: Text(
                              '${user?.name ?? 'Desconhecido'} • '
                              '$totalItems itens • '
                              '${menu.isPublic ? 'Público' : 'Privado'}'
                              '${isOwner ? ' • Seu cardápio' : ''}',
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
                      },
                    ),
        ),
      ],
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