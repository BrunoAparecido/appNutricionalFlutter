import 'dart:io';
import 'package:bcrypt/bcrypt.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

part 'database.g.dart';

// Tabela de Usuários
class Users extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 100)();
  TextColumn get password => text().withLength(min: 1)();
  TextColumn get photo => text().nullable()();
  DateTimeColumn get birthDate => dateTime()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

// Tabela de Alimentos
class Foods extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 100)();
  TextColumn get photo => text().nullable()();
  TextColumn get category => text()(); // café, almoço, janta
  TextColumn get type => text()(); // bebida, proteína, carboidrato, fruta, grão
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

// Tabela de Cardápios - ATUALIZADA COM VISIBILIDADE
@DataClassName('Menu')
class Menus extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 100)();
  IntColumn get userId => integer().references(Users, #id, onDelete: KeyAction.cascade)();
  BoolColumn get isPublic => boolean().withDefault(const Constant(true))(); // NOVO CAMPO
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

// Tabela de Itens do Cardápio (relacionamento N:N)
class MenuItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get menuId => integer().references(Menus, #id, onDelete: KeyAction.cascade)();
  IntColumn get foodId => integer().references(Foods, #id, onDelete: KeyAction.cascade)();
  TextColumn get mealType => text()(); // café, almoço, janta
}

// NOVA TABELA: Compartilhamento de Cardápios
class MenuShares extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get menuId => integer().references(Menus, #id, onDelete: KeyAction.cascade)();
  IntColumn get sharedWithUserId => integer().references(Users, #id, onDelete: KeyAction.cascade)();
  DateTimeColumn get sharedAt => dateTime().withDefault(currentDateAndTime)();
  
  @override
  Set<Column> get primaryKey => {menuId, sharedWithUserId};
}

// Tabela de Sessão (para controle de login)
class Sessions extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get userId => integer().references(Users, #id, onDelete: KeyAction.cascade)();
  DateTimeColumn get loginAt => dateTime().withDefault(currentDateAndTime)();
}

@DriftDatabase(tables: [Users, Foods, Menus, MenuItems, MenuShares, Sessions])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onCreate: (Migrator m) async {
        await m.createAll();
      },
      onUpgrade: (Migrator m, int from, int to) async {
        if (from < 2) {
          // Adicionar coluna isPublic na tabela Menus
          await m.addColumn(menus, menus.isPublic);
          // Criar tabela MenuShares
          await m.createTable(menuShares);
        }
      },
    );
  }

   Future<User?> authenticateUser(String name, String password) async {
  final user = await (select(users)
    ..where((u) => u.name.equals(name)))
    .getSingleOrNull();

  if (user == null) return null;

  final isPasswordValid = BCrypt.checkpw(password, user.password);
  return isPasswordValid ? user : null;
}

  // CRUD Usuários
  Future<List<User>> getAllUsers() => select(users).get();
  
  Future<User?> getUserById(int id) => 
    (select(users)..where((u) => u.id.equals(id))).getSingleOrNull();
  
  Future<User?> getUserByName(String name) =>
    (select(users)..where((u) => u.name.equals(name))).getSingleOrNull();
  
  Future<int> insertUser(UsersCompanion user) async {
    final hashedPassword = BCrypt.hashpw(user.password.value, BCrypt.gensalt());
    final userToInsert = user.copyWith(password: Value(hashedPassword));
    return into(users).insert(userToInsert);
  }
  
  Future<bool> updateUser(User user) => update(users).replace(user);
  
  Future<int> deleteUser(int id) => 
    (delete(users)..where((u) => u.id.equals(id))).go();

  // CRUD Alimentos
  Future<List<Food>> getAllFoods() => select(foods).get();
  
  Future<Food?> getFoodById(int id) => 
    (select(foods)..where((f) => f.id.equals(id))).getSingleOrNull();
  
  Future<List<Food>> getFoodsByCategory(String category) =>
    (select(foods)..where((f) => f.category.equals(category))).get();
  
  Future<Food?> getFoodByName(String name) =>
    (select(foods)..where((f) => f.name.equals(name))).getSingleOrNull();
  
  Future<int> insertFood(FoodsCompanion food) => into(foods).insert(food);
  
  Future<bool> updateFood(Food food) => update(foods).replace(food);
  
  Future<int> deleteFood(int id) => 
    (delete(foods)..where((f) => f.id.equals(id))).go();

  // CRUD Cardápios
  Future<List<Menu>> getAllMenus() => select(menus).get();
  
  Future<Menu?> getMenuById(int id) => 
    (select(menus)..where((m) => m.id.equals(id))).getSingleOrNull();
  
  Future<List<Menu>> getMenusByUserId(int userId) =>
    (select(menus)..where((m) => m.userId.equals(userId))).get();
  
  Future<int> insertMenu(MenusCompanion menu) => into(menus).insert(menu);
  
  Future<bool> updateMenu(Menu menu) => update(menus).replace(menu);
  
  Future<int> deleteMenu(int id) => 
    (delete(menus)..where((m) => m.id.equals(id))).go();

  // NOVOS MÉTODOS: Buscar cardápios visíveis para um usuário
  Future<List<Menu>> getVisibleMenusForUser(int currentUserId) async {
    // Buscar cardápios públicos
    final publicMenus = await (select(menus)
      ..where((m) => m.isPublic.equals(true)))
      .get();
    
    // Buscar cardápios do próprio usuário
    final ownMenus = await (select(menus)
      ..where((m) => m.userId.equals(currentUserId) & m.isPublic.equals(false)))
      .get();
    
    // Buscar cardápios compartilhados com o usuário
    final sharedMenuIds = await (select(menuShares)
      ..where((ms) => ms.sharedWithUserId.equals(currentUserId)))
      .get();
    
    final sharedMenus = <Menu>[];
    for (var share in sharedMenuIds) {
      final menu = await getMenuById(share.menuId);
      if (menu != null && !menu.isPublic) {
        sharedMenus.add(menu);
      }
    }
    
    // Combinar todos e remover duplicatas
    final allMenus = {...publicMenus, ...ownMenus, ...sharedMenus}.toList();
    allMenus.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    
    return allMenus;
  }

  // Buscar cardápios de um usuário específico visíveis para outro usuário
  Future<List<Menu>> getUserMenusVisibleTo(int targetUserId, int currentUserId) async {
    final userMenus = await getMenusByUserId(targetUserId);
    
    if (targetUserId == currentUserId) {
      // Se for o próprio usuário, mostrar todos
      return userMenus;
    }
    
    // Filtrar apenas públicos e compartilhados
    final visibleMenus = <Menu>[];
    for (var menu in userMenus) {
      if (menu.isPublic) {
        visibleMenus.add(menu);
      } else {
        // Verificar se foi compartilhado
        final isShared = await isMenuSharedWith(menu.id, currentUserId);
        if (isShared) {
          visibleMenus.add(menu);
        }
      }
    }
    
    return visibleMenus;
  }

  // Buscar cardápios que contém um alimento específico
  Future<List<Menu>> getMenusWithFood(int foodId, int currentUserId) async {
    final query = select(menus).join([
      innerJoin(menuItems, menuItems.menuId.equalsExp(menus.id)),
    ])..where(menuItems.foodId.equals(foodId));
    
    final result = await query.get();
    final allMenusWithFood = result.map((row) => row.readTable(menus)).toList();
    
    // Filtrar apenas os visíveis para o usuário
    final visibleMenus = <Menu>[];
    for (var menu in allMenusWithFood) {
      if (menu.isPublic || menu.userId == currentUserId) {
        visibleMenus.add(menu);
      } else {
        final isShared = await isMenuSharedWith(menu.id, currentUserId);
        if (isShared) {
          visibleMenus.add(menu);
        }
      }
    }
    
    return visibleMenus;
  }

  // CRUD Itens do Cardápio
  Future<List<MenuItem>> getMenuItemsByMenuId(int menuId) =>
    (select(menuItems)..where((mi) => mi.menuId.equals(menuId))).get();
  
  Future<int> insertMenuItem(MenuItemsCompanion item) => 
    into(menuItems).insert(item);
  
  Future<int> deleteMenuItem(int id) => 
    (delete(menuItems)..where((mi) => mi.id.equals(id))).go();
  
  // Buscar alimentos de um cardápio específico
  Future<List<Food>> getFoodsFromMenu(int menuId) async {
    final query = select(foods).join([
      innerJoin(menuItems, menuItems.foodId.equalsExp(foods.id)),
    ])..where(menuItems.menuId.equals(menuId));
    
    final result = await query.get();
    return result.map((row) => row.readTable(foods)).toList();
  }
  
  // Buscar itens do cardápio com alimentos
  Future<Map<String, List<Food>>> getMenuWithFoods(int menuId) async {
    final items = await getMenuItemsByMenuId(menuId);
    final Map<String, List<Food>> result = {
      'café': [],
      'almoço': [],
      'janta': [],
    };
    
    for (var item in items) {
      final food = await getFoodById(item.foodId);
      if (food != null) {
        result[item.mealType]?.add(food);
      }
    }
    
    return result;
  }

  // CRUD Compartilhamento de Cardápios
  Future<int> shareMenu(int menuId, int sharedWithUserId) {
    return into(menuShares).insert(
      MenuSharesCompanion.insert(
        menuId: menuId,
        sharedWithUserId: sharedWithUserId, 
        id: 0,
      ),
      mode: InsertMode.insertOrIgnore,
    );
  }
  
  Future<int> unshareMenu(int menuId, int sharedWithUserId) {
    return (delete(menuShares)
      ..where((ms) => 
        ms.menuId.equals(menuId) & 
        ms.sharedWithUserId.equals(sharedWithUserId)))
      .go();
  }
  
  Future<List<MenuShare>> getMenuShares(int menuId) {
    return (select(menuShares)..where((ms) => ms.menuId.equals(menuId))).get();
  }
  
  Future<bool> isMenuSharedWith(int menuId, int userId) async {
    final share = await (select(menuShares)
      ..where((ms) => 
        ms.menuId.equals(menuId) & 
        ms.sharedWithUserId.equals(userId)))
      .getSingleOrNull();
    return share != null;
  }
  
  Future<List<User>> getUsersSharedWith(int menuId) async {
    final shares = await getMenuShares(menuId);
    final users = <User>[];
    for (var share in shares) {
      final user = await getUserById(share.sharedWithUserId);
      if (user != null) {
        users.add(user);
      }
    }
    return users;
  }

  // Sessão (Login)
  Future<Session?> getCurrentSession() => 
    (select(sessions)..orderBy([(s) => OrderingTerm.desc(s.loginAt)]))
      .getSingleOrNull();
  
  Future<int> createSession(int userId) => 
    into(sessions).insert(SessionsCompanion.insert(userId: userId));
  
  Future<int> clearSessions() => delete(sessions).go();
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'cardapio.sqlite'));
    return NativeDatabase(file);
  });
}