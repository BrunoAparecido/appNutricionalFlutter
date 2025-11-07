import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../database/database.dart';
import 'package:nutricao_application/helpers/cached_image_widget.dart';

class ShareScreen extends StatefulWidget {
  const ShareScreen({super.key});

  @override
  State<ShareScreen> createState() => _ShareScreenState();
}

class _ShareScreenState extends State<ShareScreen> {
  List<Menu> _menus = [];
  Map<int, User> _users = {};
  Map<int, Map<String, List<Food>>> _menusWithFoods = {};
  Map<int, List<User>> _sharedUsers = {};
  bool _isLoading = true;
  int? _currentUserId;

  @override
  void initState() {
    super.initState();
    _loadMenus();
  }

  Future<void> _loadMenus() async {
    final database = Provider.of<AppDatabase>(context, listen: false);
    
    final session = await database.getCurrentSession();
    _currentUserId = session?.userId;
    
    if (_currentUserId == null) {
      setState(() => _isLoading = false);
      return;
    }
    
    final menus = await database.getAllMenus();
    
    for (var menu in menus) {
      final user = await database.getUserById(menu.userId);
      if (user != null) {
        _users[menu.userId] = user;
      }
      
      final menuWithFoods = await database.getMenuWithFoods(menu.id);
      _menusWithFoods[menu.id] = menuWithFoods;
      
      final sharedWith = await database.getUsersSharedWith(menu.id);
      _sharedUsers[menu.id] = sharedWith;
    }
    
    setState(() {
      _menus = menus;
      _isLoading = false;
    });
  }

  void _shareMenuExternal(Menu menu) {
    final user = _users[menu.userId];
    final foods = _menusWithFoods[menu.id] ?? {};
    
    final breakfast = foods['café'] ?? [];
    final lunch = foods['almoço'] ?? [];
    final dinner = foods['janta'] ?? [];
    
    String buildFoodList(List<Food> items) {
      if (items.isEmpty) return '   Nenhum item';
      return items.map((f) => '   • ${f.name}').join('\n');
    }
    
    final text = '''
🍽️ MenuMaster - Cardápio

📝 Nome: ${menu.name}
👤 Criado por: ${user?.name ?? 'Desconhecido'}
🔒 Visibilidade: ${menu.isPublic ? 'Público' : 'Privado'}
📅 Data: ${menu.createdAt.day.toString().padLeft(2, '0')}/${menu.createdAt.month.toString().padLeft(2, '0')}/${menu.createdAt.year}

☕ CAFÉ DA MANHÃ:
${buildFoodList(breakfast)}

🍽️ ALMOÇO:
${buildFoodList(lunch)}

🌙 JANTA:
${buildFoodList(dinner)}

Compartilhado via MenuMaster
    ''';

    Share.share(text, subject: 'Cardápio: ${menu.name}');
  }

  Future<void> _shareMenuInternal(Menu menu) async {
    final database = Provider.of<AppDatabase>(context, listen: false);
    
    final allUsers = await database.getAllUsers();
    final availableUsers = allUsers
        .where((u) => u.id != _currentUserId)
        .toList();
    
    if (!mounted) return;
    
    if (availableUsers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Não há outros usuários para compartilhar'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }
    
    final sharedWith = _sharedUsers[menu.id] ?? [];
    final sharedUserIds = sharedWith.map((u) => u.id).toSet();
    
    showDialog(
      context: context,
      builder: (context) => _ShareMenuDialog(
        menu: menu,
        availableUsers: availableUsers,
        alreadySharedIds: sharedUserIds,
        onShare: (selectedUsers) async {
          try {
            for (var user in selectedUsers) {
              await database.shareMenu(menu.id, user.id);
            }
            
            if (!mounted) return;
            
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'Cardápio compartilhado com ${selectedUsers.length} usuário(s)!',
                ),
                backgroundColor: Colors.green,
              ),
            );
            
            _loadMenus();
          } catch (e) {
            if (!mounted) return;
            
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Erro ao compartilhar: $e'),
                backgroundColor: Colors.red,
              ),
            );
          }
        },
      ),
    );
  }

  Future<void> _manageSharedUsers(Menu menu) async {
    final sharedWith = _sharedUsers[menu.id] ?? [];
    
    if (sharedWith.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Este cardápio não foi compartilhado com ninguém'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }
    
    showDialog(
      context: context,
      builder: (context) => _ManageSharedUsersDialog(
        menu: menu,
        sharedUsers: sharedWith,
        onRemove: (user) async {
          final database = Provider.of<AppDatabase>(context, listen: false);
          
          try {
            await database.unshareMenu(menu.id, user.id);
            
            if (!mounted) return;
            
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Compartilhamento removido de ${user.name}'),
                backgroundColor: Colors.green,
              ),
            );
            
            Navigator.pop(context);
            _loadMenus();
          } catch (e) {
            if (!mounted) return;
            
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Erro ao remover compartilhamento: $e'),
                backgroundColor: Colors.red,
              ),
            );
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Compartilhar Cardápios'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _menus.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.restaurant_menu_outlined, size: 80, color: Colors.grey),
                      SizedBox(height: 16),
                      Text(
                        'Nenhum cardápio cadastrado',
                        style: TextStyle(fontSize: 18, color: Colors.grey),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _menus.length,
                  itemBuilder: (context, index) {
                    final menu = _menus[index];
                    final user = _users[menu.userId];
                    final foods = _menusWithFoods[menu.id] ?? {};
                    final sharedWith = _sharedUsers[menu.id] ?? [];
                    
                    final totalItems = (foods['café']?.length ?? 0) +
                                      (foods['almoço']?.length ?? 0) +
                                      (foods['janta']?.length ?? 0);
                    
                    final isOwner = menu.userId == _currentUserId;
                    final canShareInternal = isOwner && !menu.isPublic;
                    
                    return Card(
                      elevation: 2,
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ExpansionTile(
                        leading: CircleAvatar(
                          backgroundColor: menu.isPublic ? Colors.green : Colors.orange,
                          child: Icon(
                            menu.isPublic ? Icons.public : Icons.lock,
                            color: Colors.white,
                          ),
                        ),
                        title: Text(
                          menu.name,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${user?.name ?? 'Desconhecido'} • $totalItems itens • '
                              '${menu.isPublic ? 'Público' : 'Privado'}',
                            ),
                            if (isOwner && sharedWith.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  'Compartilhado com ${sharedWith.length} usuário(s)',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Colors.blue,
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                ElevatedButton.icon(
                                  onPressed: () => _shareMenuExternal(menu),
                                  icon: const Icon(Icons.share),
                                  label: const Text('Compartilhar Externamente'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.teal,
                                    foregroundColor: Colors.white,
                                  ),
                                ),
                                if (canShareInternal) ...[
                                  const SizedBox(height: 8),
                                  ElevatedButton.icon(
                                    onPressed: () => _shareMenuInternal(menu),
                                    icon: const Icon(Icons.person_add),
                                    label: const Text('Compartilhar com Usuários'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.blue,
                                      foregroundColor: Colors.white,
                                    ),
                                  ),
                                ],
                                if (isOwner && sharedWith.isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  OutlinedButton.icon(
                                    onPressed: () => _manageSharedUsers(menu),
                                    icon: const Icon(Icons.people),
                                    label: const Text('Gerenciar Compartilhamentos'),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: Colors.blue,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
    );
  }
}

class _ShareMenuDialog extends StatefulWidget {
  final Menu menu;
  final List<User> availableUsers;
  final Set<int> alreadySharedIds;
  final Function(List<User>) onShare;

  const _ShareMenuDialog({
    required this.menu,
    required this.availableUsers,
    required this.alreadySharedIds,
    required this.onShare,
  });

  @override
  State<_ShareMenuDialog> createState() => _ShareMenuDialogState();
}

class _ShareMenuDialogState extends State<_ShareMenuDialog> {
  final Set<int> _selectedUserIds = {};

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Compartilhar "${widget.menu.name}"'),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Selecione os usuários com quem deseja compartilhar:',
              style: TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 16),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: widget.availableUsers.length,
                itemBuilder: (context, index) {
                  final user = widget.availableUsers[index];
                  final isAlreadyShared = widget.alreadySharedIds.contains(user.id);
                  final isSelected = _selectedUserIds.contains(user.id);
                  
                  return CheckboxListTile(
                    value: isSelected,
                    enabled: !isAlreadyShared,
                    onChanged: (value) {
                      setState(() {
                        if (value == true) {
                          _selectedUserIds.add(user.id);
                        } else {
                          _selectedUserIds.remove(user.id);
                        }
                      });
                    },
                    title: Text(user.name),
                    subtitle: isAlreadyShared
                        ? const Text(
                            'Já compartilhado',
                            style: TextStyle(
                              color: Colors.blue,
                              fontSize: 12,
                            ),
                          )
                        : null,
                    secondary: CachedImageWidget(
                      imagePath: user.photo,
                      size: 40,
                      isCircular: true,
                      defaultIcon: Icons.person,
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: _selectedUserIds.isEmpty
              ? null
              : () {
                  final selectedUsers = widget.availableUsers
                      .where((u) => _selectedUserIds.contains(u.id))
                      .toList();
                  widget.onShare(selectedUsers);
                  Navigator.pop(context);
                },
          child: Text(
            'Compartilhar (${_selectedUserIds.length})',
          ),
        ),
      ],
    );
  }
}

class _ManageSharedUsersDialog extends StatelessWidget {
  final Menu menu;
  final List<User> sharedUsers;
  final Function(User) onRemove;

  const _ManageSharedUsersDialog({
    required this.menu,
    required this.sharedUsers,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Compartilhado com'),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Cardápio "${menu.name}" está compartilhado com:',
              style: const TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 16),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: sharedUsers.length,
                itemBuilder: (context, index) {
                  final user = sharedUsers[index];
                  return ListTile(
                    leading: CachedImageWidget(
                      imagePath: user.photo,
                      size: 40,
                      isCircular: true,
                      defaultIcon: Icons.person,
                    ),
                    title: Text(user.name),
                    trailing: IconButton(
                      icon: const Icon(Icons.remove_circle, color: Colors.red),
                      onPressed: () {
                        showDialog(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: const Text('Confirmar'),
                            content: Text(
                              'Deseja remover o compartilhamento com ${user.name}?',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context),
                                child: const Text('Cancelar'),
                              ),
                              ElevatedButton(
                                onPressed: () {
                                  Navigator.pop(context);
                                  onRemove(user);
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.red,
                                  foregroundColor: Colors.white,
                                ),
                                child: const Text('Remover'),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Fechar'),
        ),
      ],
    );
  }
}