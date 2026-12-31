import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/daily_income.dart';
import '../models/expense.dart';
import '../models/product.dart';
import '../models/product_group.dart';
import '../models/goal.dart';
import '../models/savings_distribution.dart';
import '../models/app_notification.dart';
import '../models/budget.dart';
import '../models/subcategory.dart';
import '../models/redistribution_config.dart';
import '../models/redistribution_preset.dart';
import '../models/category_model.dart';
import 'auth_service.dart';

class FirebaseService {
  static const String _baseUrl =
      'https://pokefinanzas-default-rtdb.europe-west1.firebasedatabase.app';

  static const Duration _timeout = Duration(seconds: 15);

  static String? get _userId => AuthService.currentUser?.uid;
  static String? get _token => AuthService.idToken;

  static String _userPath() => 'users/${_userId}';

  // === SAVING (write-through to Firebase) ===

  static Future<bool> saveIncome(DailyIncome income) async {
    if (_userId == null) return false;
    try {
      final url = Uri.parse('$_baseUrl/${_userPath()}/incomes/${income.id}.json?auth=$_token');
      final response = await http.put(url, body: jsonEncode(income.toMap())).timeout(_timeout);
      if (response.statusCode != 200) return false;
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<void> deleteIncome(String incomeId) async {
    if (_userId == null) return;
    try {
      final url = Uri.parse('$_baseUrl/${_userPath()}/incomes/$incomeId.json?auth=$_token');
      await http.delete(url).timeout(_timeout);
    } catch (_) {}
  }

  static Future<bool> saveExpense(Expense expense) async {
    if (_userId == null) return false;
    try {
      final url = Uri.parse('$_baseUrl/${_userPath()}/expenses/${expense.id}.json?auth=$_token');
      final response = await http.put(url, body: jsonEncode(expense.toMap())).timeout(_timeout);
      if (response.statusCode != 200) return false;
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<void> deleteExpense(String expenseId) async {
    if (_userId == null) return;
    try {
      final url = Uri.parse('$_baseUrl/${_userPath()}/expenses/$expenseId.json?auth=$_token');
      await http.delete(url).timeout(_timeout);
    } catch (_) {}
  }

  static Future<void> saveProduct(Product product) async {
    if (_userId == null) return;
    try {
      final url = Uri.parse('$_baseUrl/${_userPath()}/products/${product.id}.json?auth=$_token');
      await http.put(url, body: jsonEncode(product.toMap())).timeout(_timeout);
    } catch (_) {}
  }

  static Future<void> deleteProduct(String productId) async {
    if (_userId == null) return;
    try {
      final url = Uri.parse('$_baseUrl/${_userPath()}/products/$productId.json?auth=$_token');
      await http.delete(url).timeout(_timeout);
    } catch (_) {}
  }

  // === PRODUCT GROUPS ===

  static Future<void> saveProductGroup(ProductGroup group) async {
    if (_userId == null) return;
    try {
      final url = Uri.parse('$_baseUrl/${_userPath()}/product_groups/${group.id}.json?auth=$_token');
      await http.put(url, body: jsonEncode(group.toMap())).timeout(_timeout);
    } catch (_) {}
  }

  static Future<void> deleteProductGroup(String groupId) async {
    if (_userId == null) return;
    try {
      final url = Uri.parse('$_baseUrl/${_userPath()}/product_groups/$groupId.json?auth=$_token');
      await http.delete(url).timeout(_timeout);
    } catch (_) {}
  }

  static Future<List<ProductGroup>> loadProductGroups() async {
    if (_userId == null) return [];
    try {
      final url = Uri.parse('$_baseUrl/${_userPath()}/product_groups.json?auth=$_token');
      final response = await http.get(url).timeout(_timeout);
      if (response.statusCode == 200 && response.body != 'null') {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final List<ProductGroup> result = [];
        for (final v in data.values) {
          try {
            result.add(ProductGroup.fromMap(v as Map<String, dynamic>));
          } catch (_) {}
        }
        return result;
      }
    } catch (_) {}
    return [];
  }

  static Future<void> saveGoal(Goal goal) async {
    if (_userId == null) return;
    try {
      final url = Uri.parse('$_baseUrl/${_userPath()}/goals/${goal.id}.json?auth=$_token');
      await http.put(url, body: jsonEncode(goal.toMap())).timeout(_timeout);
    } catch (_) {}
  }

  static Future<void> deleteGoal(String goalId) async {
    if (_userId == null) return;
    try {
      final url = Uri.parse('$_baseUrl/${_userPath()}/goals/$goalId.json?auth=$_token');
      await http.delete(url).timeout(_timeout);
    } catch (_) {}
  }

  static Future<void> saveDistribution(SavingsDistribution dist) async {
    if (_userId == null) return;
    final url = Uri.parse('$_baseUrl/${_userPath()}/distributions/${dist.id}.json?auth=$_token');
    final map = dist.toMap();
    map['categories'] = dist.categories.map((c) => c.toMap()).toList();
    final response = await http.put(url, body: jsonEncode(map)).timeout(_timeout);
    if (response.statusCode != 200) {
      throw Exception('Failed to save distribution: ${response.statusCode} ${response.body}');
    }
  }

  static Future<void> deleteDistribution(String distId) async {
    if (_userId == null) return;
    try {
      final url = Uri.parse('$_baseUrl/${_userPath()}/distributions/$distId.json?auth=$_token');
      await http.delete(url).timeout(_timeout);
    } catch (_) {}
  }

  // Balance adjustments (manual corrections for cash/bank/savings)
  static Future<Map<String, double>> loadBalanceAdjustments() async {
    if (_userId == null) return {};
    try {
      final url = Uri.parse('$_baseUrl/${_userPath()}/balanceAdjustments.json?auth=$_token');
      final response = await http.get(url).timeout(_timeout);
      if (response.statusCode == 200 && response.body != 'null') {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        return data.map((k, v) => MapEntry(k, (v as num).toDouble()));
      }
    } catch (_) {}
    return {};
  }

  static Future<void> saveBalanceAdjustments(Map<String, double> adjustments) async {
    if (_userId == null) return;
    try {
      final url = Uri.parse('$_baseUrl/${_userPath()}/balanceAdjustments.json?auth=$_token');
      await http.put(url, body: jsonEncode(adjustments)).timeout(_timeout);
    } catch (_) {}
  }

  static Future<void> deleteAllDistributions() async {
    if (_userId == null) return;
    final url = Uri.parse('$_baseUrl/${_userPath()}/distributions.json?auth=$_token');
    final response = await http.delete(url).timeout(_timeout);
    if (response.statusCode != 200) {
      throw Exception('Failed to delete distributions: ${response.statusCode} ${response.body}');
    }
  }

  static Future<bool> saveNotification(AppNotification notif) async {
    if (_userId == null) return false;
    try {
      final url = Uri.parse('$_baseUrl/${_userPath()}/notifications/${notif.id}.json?auth=$_token');
      final response = await http.put(url, body: jsonEncode(notif.toMap())).timeout(_timeout);
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  static Future<void> deleteNotification(String notifId) async {
    if (_userId == null) return;
    try {
      final url = Uri.parse('$_baseUrl/${_userPath()}/notifications/$notifId.json?auth=$_token');
      await http.delete(url).timeout(_timeout);
    } catch (_) {}
  }

  static Future<void> deleteAllNotifications() async {
    if (_userId == null) return;
    try {
      final url = Uri.parse('$_baseUrl/${_userPath()}/notifications.json?auth=$_token');
      await http.delete(url).timeout(_timeout);
    } catch (_) {}
  }

  // === LOADING (from Firebase as primary source) ===

  static Future<List<DailyIncome>> loadIncomes() async {
    if (_userId == null) return [];
    try {
      final url = Uri.parse('$_baseUrl/${_userPath()}/incomes.json?auth=$_token');
      final response = await http.get(url).timeout(_timeout);
      if (response.statusCode == 200 && response.body != 'null') {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final List<DailyIncome> result = [];
        for (final v in data.values) {
          try {
            result.add(DailyIncome.fromMap(v as Map<String, dynamic>));
          } catch (_) {}
        }
        return result;
      }
    } catch (_) {}
    return [];
  }

  static Future<List<Expense>> loadExpenses() async {
    if (_userId == null) return [];
    try {
      final url = Uri.parse('$_baseUrl/${_userPath()}/expenses.json?auth=$_token');
      final response = await http.get(url).timeout(_timeout);
      if (response.statusCode == 200 && response.body != 'null') {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final List<Expense> result = [];
        for (final v in data.values) {
          try {
            result.add(Expense.fromMap(v as Map<String, dynamic>));
          } catch (_) {}
        }
        return result;
      }
    } catch (_) {}
    return [];
  }

  static Future<List<Product>> loadProducts() async {
    if (_userId == null) return [];
    try {
      final url = Uri.parse('$_baseUrl/${_userPath()}/products.json?auth=$_token');
      final response = await http.get(url).timeout(_timeout);
      if (response.statusCode == 200 && response.body != 'null') {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final List<Product> result = [];
        for (final v in data.values) {
          try {
            result.add(Product.fromMap(v as Map<String, dynamic>));
          } catch (_) {}
        }
        return result;
      }
    } catch (_) {}
    return [];
  }

  static Future<List<Goal>> loadGoals() async {
    if (_userId == null) return [];
    try {
      final url = Uri.parse('$_baseUrl/${_userPath()}/goals.json?auth=$_token');
      final response = await http.get(url).timeout(_timeout);
      if (response.statusCode == 200 && response.body != 'null') {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final List<Goal> result = [];
        for (final v in data.values) {
          try {
            result.add(Goal.fromMap(v as Map<String, dynamic>));
          } catch (_) {}
        }
        return result;
      }
    } catch (_) {}
    return [];
  }

  static Future<List<SavingsDistribution>> loadDistributions() async {
    if (_userId == null) return [];
    try {
      final url = Uri.parse('$_baseUrl/${_userPath()}/distributions.json?auth=$_token');
      final response = await http.get(url).timeout(_timeout);
      if (response.statusCode == 200 && response.body != 'null') {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final List<SavingsDistribution> result = [];
        for (final v in data.values) {
          try {
            final map = v as Map<String, dynamic>;
            if (map['categories'] is List) {
              map['categories'] = (map['categories'] as List)
                  .map((c) => (c as Map<String, dynamic>))
                  .toList();
            }
            result.add(SavingsDistribution.fromMap(map));
          } catch (_) {}
        }
        return result;
      }
    } catch (_) {}
    return [];
  }

  static Future<List<AppNotification>> loadNotifications() async {
    if (_userId == null) return [];
    try {
      final url = Uri.parse('$_baseUrl/${_userPath()}/notifications.json?auth=$_token');
      final response = await http.get(url).timeout(_timeout);
      if (response.statusCode == 200 && response.body != 'null') {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final List<AppNotification> result = [];
        for (final v in data.values) {
          try {
            result.add(AppNotification.fromMap(v as Map<String, dynamic>));
          } catch (_) {}
        }
        return result;
      }
    } catch (_) {}
    return [];
  }

  // === DELETE ALL USER DATA ===

  // === BUDGETS ===

  static Future<void> saveBudget(Budget budget) async {
    if (_userId == null) return;
    try {
      final url = Uri.parse('$_baseUrl/${_userPath()}/budgets/${budget.id}.json?auth=$_token');
      await http.put(url, body: jsonEncode(budget.toMap())).timeout(_timeout);
    } catch (_) {}
  }

  static Future<void> deleteBudget(String budgetId) async {
    if (_userId == null) return;
    try {
      final url = Uri.parse('$_baseUrl/${_userPath()}/budgets/$budgetId.json?auth=$_token');
      await http.delete(url).timeout(_timeout);
    } catch (_) {}
  }

  static Future<List<Budget>> loadBudgets() async {
    if (_userId == null) return [];
    try {
      final url = Uri.parse('$_baseUrl/${_userPath()}/budgets.json?auth=$_token');
      final response = await http.get(url).timeout(_timeout);
      if (response.statusCode == 200 && response.body != 'null') {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final List<Budget> result = [];
        for (final v in data.values) {
          try {
            result.add(Budget.fromMap(v as Map<String, dynamic>));
          } catch (_) {}
        }
        return result;
      }
    } catch (_) {}
    return [];
  }

  // === SUBCATEGORIES ===

  static Future<void> saveSubcategory(Subcategory subcategory) async {
    if (_userId == null) return;
    try {
      final url = Uri.parse('$_baseUrl/${_userPath()}/subcategories/${subcategory.id}.json?auth=$_token');
      await http.put(url, body: jsonEncode(subcategory.toMap())).timeout(_timeout);
    } catch (_) {}
  }

  static Future<void> deleteSubcategory(String subcategoryId) async {
    if (_userId == null) return;
    try {
      final url = Uri.parse('$_baseUrl/${_userPath()}/subcategories/$subcategoryId.json?auth=$_token');
      await http.delete(url).timeout(_timeout);
    } catch (_) {}
  }

  static Future<List<Subcategory>> loadSubcategories() async {
    if (_userId == null) return [];
    try {
      final url = Uri.parse('$_baseUrl/${_userPath()}/subcategories.json?auth=$_token');
      final response = await http.get(url).timeout(_timeout);
      if (response.statusCode == 200 && response.body != 'null') {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final List<Subcategory> result = [];
        for (final v in data.values) {
          try {
            result.add(Subcategory.fromMap(v as Map<String, dynamic>));
          } catch (_) {}
        }
        return result;
      }
    } catch (_) {}
    return [];
  }

  // === REDISTRIBUTION SETTINGS ===

  static Future<void> saveGlobalRedistributionDay(int day) async {
    if (_userId == null) return;
    try {
      final url = Uri.parse('$_baseUrl/${_userPath()}/redistributionSettings/globalRedistributionDay.json?auth=$_token');
      await http.put(url, body: jsonEncode(day)).timeout(_timeout);
    } catch (_) {}
  }

  static Future<int> loadGlobalRedistributionDay() async {
    if (_userId == null) return 1;
    try {
      final url = Uri.parse('$_baseUrl/${_userPath()}/redistributionSettings/globalRedistributionDay.json?auth=$_token');
      final response = await http.get(url).timeout(_timeout);
      if (response.statusCode == 200 && response.body != 'null') {
        return jsonDecode(response.body) as int;
      }
    } catch (_) {}
    return 1;
  }

  static Future<void> saveRedistributionEnabled(bool enabled) async {
    if (_userId == null) return;
    try {
      final url = Uri.parse('$_baseUrl/${_userPath()}/redistributionSettings/redistributionEnabled.json?auth=$_token');
      await http.put(url, body: jsonEncode(enabled)).timeout(_timeout);
    } catch (_) {}
  }

  static Future<bool> loadRedistributionEnabled() async {
    if (_userId == null) return true;
    try {
      final url = Uri.parse('$_baseUrl/${_userPath()}/redistributionSettings/redistributionEnabled.json?auth=$_token');
      final response = await http.get(url).timeout(_timeout);
      if (response.statusCode == 200 && response.body != 'null') {
        return jsonDecode(response.body) as bool;
      }
    } catch (_) {}
    return true;
  }

  static Future<void> saveAutoRedistributionEnabled(bool enabled) async {
    if (_userId == null) return;
    try {
      final url = Uri.parse('$_baseUrl/${_userPath()}/redistributionSettings/autoRedistributionEnabled.json?auth=$_token');
      await http.put(url, body: jsonEncode(enabled)).timeout(_timeout);
    } catch (_) {}
  }

  static Future<bool> loadAutoRedistributionEnabled() async {
    if (_userId == null) return true;
    try {
      final url = Uri.parse('$_baseUrl/${_userPath()}/redistributionSettings/autoRedistributionEnabled.json?auth=$_token');
      final response = await http.get(url).timeout(_timeout);
      if (response.statusCode == 200 && response.body != 'null') {
        return jsonDecode(response.body) as bool;
      }
    } catch (_) {}
    return true;
  }

  static Future<void> saveRedistributionConfig(String categoryName, RedistributionConfig config) async {
    if (_userId == null) return;
    try {
      final url = Uri.parse('$_baseUrl/${_userPath()}/redistributionConfigs/$categoryName.json?auth=$_token');
      await http.put(url, body: jsonEncode(config.toMap())).timeout(_timeout);
    } catch (_) {}
  }

  static Future<Map<String, RedistributionConfig>> loadRedistributionConfigs() async {
    if (_userId == null) return {};
    try {
      final url = Uri.parse('$_baseUrl/${_userPath()}/redistributionConfigs.json?auth=$_token');
      final response = await http.get(url).timeout(_timeout);
      if (response.statusCode == 200 && response.body != 'null') {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final Map<String, RedistributionConfig> result = {};
        for (final entry in data.entries) {
          try {
            result[entry.key] = RedistributionConfig.fromMap(entry.value as Map<String, dynamic>);
          } catch (_) {}
        }
        return result;
      }
    } catch (_) {}
    return {};
  }

  static Future<void> deleteRedistributionConfig(String categoryName) async {
    if (_userId == null) return;
    try {
      final url = Uri.parse('$_baseUrl/${_userPath()}/redistributionConfigs/$categoryName.json?auth=$_token');
      await http.delete(url).timeout(_timeout);
    } catch (_) {}
  }

  // === REDISTRIBUTION PRESETS ===

  static Future<void> saveRedistributionPreset(RedistributionPreset preset) async {
    if (_userId == null) return;
    try {
      final url = Uri.parse('$_baseUrl/${_userPath()}/redistributionPresets/${preset.id}.json?auth=$_token');
      await http.put(url, body: jsonEncode(preset.toMap())).timeout(_timeout);
    } catch (_) {}
  }

  static Future<List<RedistributionPreset>> loadRedistributionPresets() async {
    if (_userId == null) return [];
    try {
      final url = Uri.parse('$_baseUrl/${_userPath()}/redistributionPresets.json?auth=$_token');
      final response = await http.get(url).timeout(_timeout);
      if (response.statusCode == 200 && response.body != 'null') {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final List<RedistributionPreset> result = [];
        for (final v in data.values) {
          try {
            result.add(RedistributionPreset.fromMap(v as Map<String, dynamic>));
          } catch (_) {}
        }
        return result;
      }
    } catch (_) {}
    return [];
  }

  static Future<void> deleteRedistributionPreset(String presetId) async {
    if (_userId == null) return;
    try {
      final url = Uri.parse('$_baseUrl/${_userPath()}/redistributionPresets/$presetId.json?auth=$_token');
      await http.delete(url).timeout(_timeout);
    } catch (_) {}
  }

  // === CATEGORIES ===

  static Future<void> saveCategory(CategoryModel category) async {
    if (_userId == null) return;
    try {
      final url = Uri.parse('$_baseUrl/${_userPath()}/categories/${category.id}.json?auth=$_token');
      await http.put(url, body: jsonEncode(category.toMap())).timeout(_timeout);
    } catch (_) {}
  }

  static Future<void> deleteCategory(String categoryId) async {
    if (_userId == null) return;
    try {
      final url = Uri.parse('$_baseUrl/${_userPath()}/categories/$categoryId.json?auth=$_token');
      await http.delete(url).timeout(_timeout);
    } catch (_) {}
  }

  static Future<List<CategoryModel>> loadCategories() async {
    if (_userId == null) return [];
    try {
      final url = Uri.parse('$_baseUrl/${_userPath()}/categories.json?auth=$_token');
      final response = await http.get(url).timeout(_timeout);
      if (response.statusCode == 200 && response.body != 'null') {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final List<CategoryModel> result = [];
        for (final v in data.values) {
          try {
            result.add(CategoryModel.fromMap(v as Map<String, dynamic>));
          } catch (_) {}
        }
        return result;
      }
    } catch (_) {}
    return [];
  }

  // === TAGS ===

  static Future<void> saveTag(String tag) async {
    if (_userId == null) return;
    try {
      final encoded = tag.replaceAll('.', '_dot_');
      final url = Uri.parse('$_baseUrl/${_userPath()}/tags/$encoded.json?auth=$_token');
      await http.put(url, body: jsonEncode(tag)).timeout(_timeout);
    } catch (_) {}
  }

  static Future<void> deleteTag(String tag) async {
    if (_userId == null) return;
    try {
      final encoded = tag.replaceAll('.', '_dot_');
      final url = Uri.parse('$_baseUrl/${_userPath()}/tags/$encoded.json?auth=$_token');
      await http.delete(url).timeout(_timeout);
    } catch (_) {}
  }

  // === DELETE ALL USER DATA ===

  static Future<void> deleteAllUserData() async {
    if (_userId == null) return;
    try {
      final url = Uri.parse('$_baseUrl/${_userPath()}.json?auth=$_token');
      await http.delete(url).timeout(_timeout);
    } catch (_) {}
  }
}
