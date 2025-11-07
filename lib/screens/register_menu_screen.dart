import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:drift/drift.dart' as drift;
import '../database/database.dart';

class RegisterMenuScreen extends StatefulWidget {
  const RegisterMenuScreen({super.key});

  @override
  State<RegisterMenuScreen> createState() => _RegisterMenuScreenState();
}

class _RegisterMenuScreenState extends State<RegisterMenuScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  
  User? _selectedUser;
  List<User> _users = [];
  
  List<Food> _breakfastFoods = [];
  List<Food> _lunchFoods = [];
  List<Food> _dinnerFoods = [];
  
  List<Food> _selectedBreakfast = [];
  List<Food> _selectedLunch = [];
  List<Food> _selectedDinner = [];
  
  bool _isPublic = true;
  
  bool _isLoading = false;
  bool _isLoadingData = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    try {
      final database = Provider.of<AppDatabase>(context, listen: false);
      
      final users = await database.getAllUsers();
      final foods = await database.getAllFoods();
      
      setState(() {
        _users = users;
        _breakfastFoods = foods.where((f) => f.category == 'café').toList();
        _lunchFoods = foods.where((f) => f.category == 'almoço').toList();
        _dinnerFoods = foods.where((f) => f.category == 'janta').toList();
        _isLoadingData = false;
      });
    } catch (e) {
      setState(() => _isLoadingData = false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erro ao carregar dados: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _saveMenu() async {
    if (!_formKey.currentState!.validate()) return;
    
    if (_selectedUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Por favor, selecione um usuário'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    if (_selectedBreakfast.length != 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Selecione exatamente 3 opções para o café'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    if (_selectedLunch.length != 5) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Selecione exatamente 5 opções para o almoço'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    if (_selectedDinner.length != 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Selecione exatamente 4 opções para a janta'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final database = Provider.of<AppDatabase>(context, listen: false);
      
      // Inserir o cardápio COM VISIBILIDADE
      final menuId = await database.insertMenu(
        MenusCompanion(
          name: drift.Value(_nameController.text.trim()),
          userId: drift.Value(_selectedUser!.id),
          isPublic: drift.Value(_isPublic), // NOVO CAMPO
        ),
      );

      // Inserir os itens do cardápio - CAFÉ
      for (final food in _selectedBreakfast) {
        await database.insertMenuItem(
          MenuItemsCompanion(
            menuId: drift.Value(menuId),
            foodId: drift.Value(food.id),
            mealType: drift.Value('café'),
          ),
        );
      }

      // Inserir os itens do cardápio - ALMOÇO
      for (final food in _selectedLunch) {
        await database.insertMenuItem(
          MenuItemsCompanion(
            menuId: drift.Value(menuId),
            foodId: drift.Value(food.id),
            mealType: drift.Value('almoço'),
          ),
        );
      }

      // Inserir os itens do cardápio - JANTA
      for (final food in _selectedDinner) {
        await database.insertMenuItem(
          MenuItemsCompanion(
            menuId: drift.Value(menuId),
            foodId: drift.Value(food.id),
            mealType: drift.Value('janta'),
          ),
        );
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cardápio cadastrado com sucesso!'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erro ao cadastrar cardápio: $e'),
          backgroundColor: Colors.red,
        ),
      );
      setState(() => _isLoading = false);
    }
  }

  Widget _buildFoodSelector(
    String title,
    List<Food> foods,
    List<Food> selectedFoods,
    int maxSelection,
    IconData icon,
  ) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: Theme.of(context).primaryColor),
                const SizedBox(width: 8),
                Text(
                  '$title (${selectedFoods.length}/$maxSelection)',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (foods.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  'Nenhum alimento cadastrado nesta categoria',
                  style: TextStyle(color: Colors.grey),
                ),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: foods.map((food) {
                  final isSelected = selectedFoods.contains(food);
                  return FilterChip(
                    selected: isSelected,
                    label: Text(food.name),
                    avatar: Icon(
                      isSelected ? Icons.check_circle : Icons.circle_outlined,
                      size: 18,
                    ),
                    onSelected: _isLoading
                        ? null
                        : (selected) {
                            setState(() {
                              if (selected) {
                                if (selectedFoods.length < maxSelection) {
                                  selectedFoods.add(food);
                                } else {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Máximo de $maxSelection itens para $title',
                                      ),
                                      backgroundColor: Colors.orange,
                                      duration: const Duration(seconds: 2),
                                    ),
                                  );
                                }
                              } else {
                                selectedFoods.remove(food);
                              }
                            });
                          },
                  );
                }).toList(),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingData) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Cadastrar Cardápio'),
        ),
        body: const Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Cadastrar Cardápio'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextFormField(
                      controller: _nameController,
                      decoration: const InputDecoration(
                        labelText: 'Nome do Cardápio *',
                        prefixIcon: Icon(Icons.menu_book),
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Por favor, informe o nome';
                        }
                        return null;
                      },
                      enabled: !_isLoading,
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<User>(
                      value: _selectedUser,
                      decoration: const InputDecoration(
                        labelText: 'Usuário *',
                        prefixIcon: Icon(Icons.person),
                        border: OutlineInputBorder(),
                      ),
                      items: _users.map((user) {
                        return DropdownMenuItem(
                          value: user,
                          child: Text(user.name),
                        );
                      }).toList(),
                      onChanged: _isLoading
                          ? null
                          : (value) {
                              setState(() {
                                _selectedUser = value;
                              });
                            },
                      hint: _users.isEmpty
                          ? const Text('Nenhum usuário cadastrado')
                          : const Text('Selecione o usuário'),
                    ),
                    const SizedBox(height: 16),
                    // NOVO CAMPO: Visibilidade
                    Container(
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: SwitchListTile(
                        title: const Text('Visibilidade do Cardápio'),
                        subtitle: Text(
                          _isPublic 
                            ? 'Público - Todos podem visualizar' 
                            : 'Privado - Apenas você e usuários compartilhados',
                          style: TextStyle(
                            color: _isPublic ? Colors.green : Colors.orange,
                            fontSize: 12,
                          ),
                        ),
                        value: _isPublic,
                        onChanged: _isLoading
                            ? null
                            : (value) {
                                setState(() {
                                  _isPublic = value;
                                });
                              },
                        secondary: Icon(
                          _isPublic ? Icons.public : Icons.lock,
                          color: _isPublic ? Colors.green : Colors.orange,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            _buildFoodSelector(
              'Café da Manhã',
              _breakfastFoods,
              _selectedBreakfast,
              3,
              Icons.free_breakfast,
            ),
            const SizedBox(height: 16),
            _buildFoodSelector(
              'Almoço',
              _lunchFoods,
              _selectedLunch,
              5,
              Icons.lunch_dining,
            ),
            const SizedBox(height: 16),
            _buildFoodSelector(
              'Janta',
              _dinnerFoods,
              _selectedDinner,
              4,
              Icons.dinner_dining,
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 50,
              child: ElevatedButton.icon(
                onPressed: _isLoading ? null : _saveMenu,
                icon: _isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.save),
                label: const Text('Salvar Cardápio'),
                style: ElevatedButton.styleFrom(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}