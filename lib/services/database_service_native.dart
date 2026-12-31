import 'package:uuid/uuid.dart';
import '../models/daily_income.dart';
import '../models/expense.dart';
import '../models/savings_distribution.dart';
import '../models/product.dart';
import '../models/product_group.dart';
import '../models/goal.dart';
import '../models/budget.dart';
import '../models/app_notification.dart';
import '../models/subcategory.dart';
import '../models/redistribution_config.dart';
import '../models/redistribution_preset.dart';
import '../models/category_model.dart';
import 'firebase_service.dart';
import 'notification_service.dart';
import 'redistribution_notifier.dart';
import 'payment_reminder_service.dart';
import 'database_service_stub.dart';

class DatabaseService implements DatabaseServiceInterface {
  static final DatabaseService instance = DatabaseService._init();
  DatabaseService._init();

  static void init() {}

  final List<dynamic> _pendingSaves = [];

  Future<void> _retryPendingSaves() async {
    final pending = List<dynamic>.from(_pendingSaves);
    _pendingSaves.clear();
    for (final item in pending) {
      if (item is DailyIncome) {
        final alreadyLoaded = _incomes.any((i) => i.id == item.id);
        final ok = await FirebaseService.saveIncome(item);
        if (!ok) {
          _pendingSaves.add(item);
        } else if (!alreadyLoaded) {
          _incomes.add(item);
        }
      } else if (item is Expense) {
        final alreadyLoaded = _expenses.any((e) => e.id == item.id);
        final ok = await FirebaseService.saveExpense(item);
        if (!ok) {
          _pendingSaves.add(item);
        } else if (!alreadyLoaded) {
          _expenses.add(item);
        }
      } else if (item is AppNotification) {
        final alreadyLoaded = _notifications.any((n) => n.id == item.id);
        final ok = await FirebaseService.saveNotification(item);
        if (!ok) {
          _pendingSaves.add(item);
        } else if (!alreadyLoaded) {
          _notifications.add(item);
        }
      }
    }
  }

  @override
  Future<void> resetForNewUser() async {
    _incomes.clear();
    _expenses.clear();
    _products.clear();
    _groups.clear();
    _distributions.clear();
    _goals.clear();
    _notifications.clear();
    _budgets.clear();
    _subcategories.clear();
    _globalRedistributionDay = 1;
    _redistributionEnabled = true;
    _redistributionConfigs.clear();
    _redistributionPresets.clear();
  }

  @override
  Future<void> syncFromFirebase() async {
    await loadAllFromFirebase();
  }

  // === INCOMES ===
  final List<DailyIncome> _incomes = [];

  @override
  Future<void> insertIncome(DailyIncome income) async {
    _incomes.removeWhere((i) => i.id == income.id);
    _incomes.add(income);
    final saved = await FirebaseService.saveIncome(income);
    if (!saved) {
      _pendingSaves.add(income);
    }
  }

  @override
  Future<List<DailyIncome>> getIncomesByMonth(int month, int year) async {
    return _incomes.where((i) => i.date.month == month && i.date.year == year).toList()
      ..sort((a, b) => a.date.compareTo(b.date));
  }

  @override
  Future<List<DailyIncome>> getAllIncomes() async {
    return List<DailyIncome>.from(_incomes)..sort((a, b) => b.date.compareTo(a.date));
  }

  Future<double> getTotalIncomeAll() async {
    double total = 0;
    for (final i in _incomes) {
      if (i.type == 'cajero') continue;
      total += i.totalAmount;
    }
    return total;
  }

  Future<double> getTotalExpensesAll() async {
    double total = 0;
    for (final e in _expenses) {
      if (e.isTransfer) continue;
      if (e.category == 'Cajero') continue;
      total += e.amount;
    }
    return total;
  }

  @override
  Future<List<DailyIncome>> getIncomesByDate(DateTime date) async {
    return _incomes.where((i) =>
        i.date.year == date.year && i.date.month == date.month && i.date.day == date.day).toList();
  }

  @override
  Future<double> getTotalIncomeByMonth(int month, int year) async {
    double total = 0;
    for (final i in await getIncomesByMonth(month, year)) {
      if (i.type == 'cajero') continue;
      total += i.totalAmount;
    }
    return total;
  }

  @override
  Future<double> getIncomesByDateRange(DateTime from, DateTime to) async {
    double total = 0;
    for (final i in _incomes) {
      if (i.type == 'cajero') continue;
      if (i.date.isAfter(from.subtract(const Duration(days: 1))) &&
          i.date.isBefore(to.add(const Duration(days: 1)))) {
        total += i.totalAmount;
      }
    }
    return total;
  }

  Future<List<DailyIncome>> getIncomeListByDateRange(DateTime from, DateTime to) async {
    return _incomes.where((i) =>
        i.date.isAfter(from.subtract(const Duration(days: 1))) &&
        i.date.isBefore(to.add(const Duration(days: 1)))).toList();
  }

  @override
  Future<void> deleteIncome(String id) async {
    _incomes.removeWhere((i) => i.id == id);
    await FirebaseService.deleteIncome(id);
  }

  @override
  Future<void> updateIncome(DailyIncome income) async {
    _incomes.removeWhere((i) => i.id == income.id);
    _incomes.add(income);
    await FirebaseService.saveIncome(income);
  }

  @override
  Future<List<DailyIncome>> getRecurringIncomes() async {
    return _incomes.where((i) => i.isRecurring).toList();
  }

  // === EXPENSES ===
  final List<Expense> _expenses = [];

  @override
  Future<void> insertExpense(Expense expense) async {
    _expenses.removeWhere((e) => e.id == expense.id);
    _expenses.add(expense);
    final saved = await FirebaseService.saveExpense(expense);
    if (!saved) {
      _pendingSaves.add(expense);
    }
  }

  @override
  Future<List<Expense>> getExpensesByMonth(int month, int year) async {
    return _expenses.where((e) => e.date.month == month && e.date.year == year).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  @override
  Future<List<Expense>> getAllExpenses() async {
    return List<Expense>.from(_expenses)..sort((a, b) => b.date.compareTo(a.date));
  }

  @override
  Future<List<Expense>> getExpensesByDate(DateTime date) async {
    return _expenses.where((e) =>
        e.date.year == date.year && e.date.month == date.month && e.date.day == date.day).toList();
  }

  @override
  Future<double> getTotalExpensesByMonth(int month, int year) async {
    double total = 0;
    for (final e in await getExpensesByMonth(month, year)) {
      if (e.isTransfer) continue;
      if (e.category == 'Cajero') continue;
      total += e.amount;
    }
    return total;
  }

  @override
  Future<double> getExpensesByDateRange(DateTime from, DateTime to) async {
    double total = 0;
    for (final e in _expenses) {
      if (e.isTransfer) continue;
      if (e.category == 'Cajero') continue;
      if (e.date.isAfter(from.subtract(const Duration(days: 1))) &&
          e.date.isBefore(to.add(const Duration(days: 1)))) {
        total += e.amount;
      }
    }
    return total;
  }

  Future<List<Expense>> getExpenseListByDateRange(DateTime from, DateTime to) async {
    return _expenses.where((e) {
      if (e.isTransfer) return false;
      if (e.category == 'Cajero') return false;
      return e.date.isAfter(from.subtract(const Duration(days: 1))) &&
          e.date.isBefore(to.add(const Duration(days: 1)));
    }).toList()..sort((a, b) => b.date.compareTo(a.date));
  }

  @override
  Future<void> deleteExpense(String id) async {
    _expenses.removeWhere((e) => e.id == id);
    await FirebaseService.deleteExpense(id);
  }

  @override
  Future<void> updateExpense(Expense expense) async {
    _expenses.removeWhere((e) => e.id == expense.id);
    _expenses.add(expense);
    await FirebaseService.saveExpense(expense);
  }

  @override
  Future<List<Expense>> getRecurringExpenses() async {
    return _expenses.where((e) => e.isRecurring).toList();
  }

  // === DISTRIBUTIONS ===
  final List<SavingsDistribution> _distributions = [];

  @override
  Future<void> insertDistribution(SavingsDistribution distribution) async {
    _distributions.removeWhere((d) => d.month == distribution.month && d.year == distribution.year);
    _distributions.add(distribution);
    await FirebaseService.saveDistribution(distribution);
  }

  Future<void> resetAllDistributions() async {
    _distributions.clear();
    await FirebaseService.deleteAllDistributions();
  }

  @override
  Future<void> resetAndRecalculateFromNow() async {
    // 1. Get current categories from the latest distribution (to preserve settings)
    SavingsDistribution? lastDist;
    for (int i = 0; i < 12; i++) {
      final m = DateTime.now().month - i;
      final y = DateTime.now().year + (m <= 0 ? -1 : 0);
      final adjMonth = m <= 0 ? m + 12 : m;
      final d = await getDistribution(adjMonth, y);
      if (d != null) {
        lastDist = d;
        break;
      }
    }

    // 2. Calculate current money: total income - total expenses (excluding Ahorro, Cajero, transfers)
    final totalIncome = await getTotalIncomeAll();
    final allExpenses = await getAllExpenses();
    double totalExpenses = 0;
    for (final e in allExpenses) {
      if (e.isTransfer) continue;
      if (e.category == 'Cajero') continue;
      if (e.isAhorroTransfer) continue;
      totalExpenses += e.amount;
    }
    final currentBalance = totalIncome - totalExpenses;

    // 3. Delete all distributions from local AND Firebase
    await resetAllDistributions();

    // 4. Verify Firebase is actually empty (guard against silent delete failures)
    try {
      final remaining = await FirebaseService.loadDistributions();
      if (remaining.isNotEmpty) {
        // Force delete again if any remain
        await FirebaseService.deleteAllDistributions();
        final checkAgain = await FirebaseService.loadDistributions();
        if (checkAgain.isNotEmpty) {
          throw Exception('No se pudieron borrar las distribuciones antiguas de Firebase');
        }
      }
    } catch (e) {
      throw Exception('Error verificando limpieza de Firebase: $e');
    }

    // 5. Create new distribution for current month starting NOW
    final now = DateTime.now();
    final currentMonth = now.month;
    final currentYear = now.year;

    List<DistributionCategory> newCategories;
    if (lastDist != null) {
      // Preserve category settings from last distribution
      newCategories = lastDist.userCategories.map((cat) => DistributionCategory(
            name: cat.name,
            fixedAmount: cat.fixedAmount,
            percentage: cat.percentage,
            isFixed: cat.isFixed,
            spentAmount: 0,
            isAutomatic: false,
            isEnabled: cat.isEnabled,
            redistributionPercentages: cat.redistributionPercentages,
          )).toList();
    } else {
      newCategories = [];
    }
    // Always add Ahorro category
    newCategories.add(DistributionCategory(
      name: 'Ahorro',
      isFixed: true,
      isAutomatic: true,
    ));

    final newDist = SavingsDistribution(
      id: '$currentYear-$currentMonth',
      month: currentMonth,
      year: currentYear,
      monthlyIncome: currentBalance,
      categories: newCategories,
      periodStartDate: now, // Period starts NOW
    );
    await insertDistribution(newDist);

    // Verify it's actually saved in Firebase by loading it back
    try {
      final verify = await FirebaseService.loadDistributions();
      final saved = verify.firstWhere(
        (d) => d.month == currentMonth && d.year == currentYear,
        orElse: () => throw Exception('Distribution not found in Firebase after save'),
      );
      if ((saved.monthlyIncome - currentBalance).abs() > 0.01) {
        throw Exception('Saved income mismatch: expected $currentBalance, got ${saved.monthlyIncome}');
      }
    } catch (e) {
      throw Exception('Failed to verify Firebase save: $e');
    }

    // Notify UI
    RedistributionNotifier.instance.notify();
  }

  @override
  Future<SavingsDistribution?> getDistribution(int month, int year) async {
    try {
      return _distributions.firstWhere((d) => d.month == month && d.year == year);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> updateDistribution(SavingsDistribution distribution) async {
    _distributions.removeWhere((d) => d.month == distribution.month && d.year == distribution.year);
    _distributions.add(distribution);
    await FirebaseService.saveDistribution(distribution);
  }

  @override
  Future<List<DistributionCategory>> getDistributionCategories(int month, int year) async {
    final dist = await getDistribution(month, year);
    return dist?.categories ?? [];
  }

  @override
  Future<SavingsDistribution?> getPreviousMonthDistribution(int currentMonth, int currentYear) async {
    final prevMonth = currentMonth == 1 ? 12 : currentMonth - 1;
    final prevYear = currentMonth == 1 ? currentYear - 1 : currentYear;
    return getDistribution(prevMonth, prevYear);
  }

  @override
  Future<double> calculateRedistributionForMonth(int currentMonth, int currentYear) async {
    final prevDist = await getPreviousMonthDistribution(currentMonth, currentYear);
    if (prevDist == null || prevDist.monthlyIncome <= 0) return 0;
    double total = 0;
    for (final cat in prevDist.categories) {
      if (cat.isAutomatic) {
        if (cat.redistributionPercentages.isEmpty) continue;
        final unspent = prevDist.getCategoryUnspentBase(cat);
        if (unspent <= 0) continue;
        final config = _redistributionConfigs[cat.name];
        final percentages = config?.redistributionPercentages.isNotEmpty == true
            ? config!.redistributionPercentages
            : cat.redistributionPercentages;
        for (final entry in percentages.entries) {
          total += unspent * entry.value / 100;
        }
      } else {
        if (!cat.isEnabled) continue;
        final unspent = prevDist.getCategoryUnspentBase(cat);
        if (unspent <= 0) continue;
        final config = _redistributionConfigs[cat.name];
        final percentages = config?.redistributionPercentages.isNotEmpty == true
            ? config!.redistributionPercentages
            : (cat.redistributionPercentages.isNotEmpty
                ? cat.redistributionPercentages
                : {cat.name: 100.0});
        for (final entry in percentages.entries) {
          total += unspent * entry.value / 100;
        }
      }
    }
    return total;
  }

  // === BALANCE ===
  @override
  Future<double> getTotalBalance() async {
    double income = 0;
    for (final i in _incomes) {
      if (i.isCashTransfer) continue;
      if (i.isAhorroTransfer) continue;
      income += i.totalAmount;
    }
    double expenses = 0;
    for (final e in _expenses) {
      if (e.isCashTransfer) continue;
      if (e.isAhorroTransfer) continue;
      expenses += e.amount;
    }
    return income - expenses;
  }

  @override
  Future<double> getTotalSavings() async {
    double total = 0;
    for (final d in _distributions) {
      total += d.savings;
    }
    return total;
  }

  @override
  Future<double> getTotalCashIncome() async {
    double total = 0;
    for (final i in _incomes) {
      if (i.isCashTransfer) {
        if (i.isCash) total += i.totalAmount;
        continue;
      }
      if (i.isAhorroTransfer) continue;
      if (i.isCash) total += i.totalAmount;
    }
    return total;
  }

  @override
  Future<double> getTotalCashExpense() async {
    double total = 0;
    for (final e in _expenses) {
      if (e.isTransfer) continue;
      if (e.isCashTransfer) {
        if (e.isCash) total += e.amount;
        continue;
      }
      if (e.isAhorroTransfer) continue;
      if (e.isCash) total += e.amount;
    }
    return total;
  }

  @override
  Future<double> getTotalBankIncome() async {
    double total = 0;
    for (final i in _incomes) {
      if (i.isCashTransfer) {
        if (!i.isCash) total += i.totalAmount;
        continue;
      }
      if (i.isAhorroTransfer) continue;
      if (!i.isCash) total += i.totalAmount;
    }
    return total;
  }

  @override
  Future<double> getTotalBankExpense() async {
    double total = 0;
    for (final e in _expenses) {
      if (e.isTransfer) continue;
      if (e.isCashTransfer) {
        if (!e.isCash) total += e.amount;
        continue;
      }
      if (e.isAhorroTransfer) continue;
      if (!e.isCash) total += e.amount;
    }
    return total;
  }

  @override
  Future<Map<String, double>> getBalanceAdjustments() async {
    return {
      'cash': _cashAdjustment,
      'bank': _bankAdjustment,
      'savings': _savingsAdjustment,
    };
  }

  @override
  Future<void> setBalanceAdjustments(Map<String, double> adjustments) async {
    _cashAdjustment = adjustments['cash'] ?? 0;
    _bankAdjustment = adjustments['bank'] ?? 0;
    _savingsAdjustment = adjustments['savings'] ?? 0;
    await FirebaseService.saveBalanceAdjustments(adjustments);
  }

  // Helper to get adjusted balances
  Future<double> getAdjustedCashBalance() async {
    return (await getTotalCashIncome()) - (await getTotalCashExpense()) + _cashAdjustment;
  }

  Future<double> getAdjustedBankBalance() async {
    return (await getTotalBankIncome()) - (await getTotalBankExpense()) + _bankAdjustment;
  }

  Future<double> getAdjustedSavingsBalance() async {
    // Calculate savings balance from expenses
    double savings = 0;
    for (final e in await getAllExpenses()) {
      if (e.category != 'Ahorro') continue;
      final isBankToAhorro = e.description != null && e.description!.startsWith('Ahorro:');
      savings += isBankToAhorro ? e.amount : -e.amount;
    }
    return savings + _savingsAdjustment;
  }

  @override
  Future<double> getCashIncomeByMonth(int month, int year) async {
    double total = 0;
    for (final i in await getIncomesByMonth(month, year)) {
      if (i.isCashTransfer) {
        if (i.isCash) total += i.totalAmount;
        continue;
      }
      if (i.isCash) total += i.totalAmount;
    }
    return total;
  }

  @override
  Future<double> getCashExpenseByMonth(int month, int year) async {
    double total = 0;
    for (final e in await getExpensesByMonth(month, year)) {
      if (e.isTransfer) continue;
      if (e.isCashTransfer) {
        if (e.isCash) total += e.amount;
        continue;
      }
      if (e.isCash) total += e.amount;
    }
    return total;
  }

  // === NOTIFICATIONS ===
  final List<AppNotification> _notifications = [];

  @override
  Future<void> insertNotification(AppNotification notification) async {
    _notifications.removeWhere((n) => n.id == notification.id);
    _notifications.add(notification);
    final saved = await FirebaseService.saveNotification(notification);
    if (!saved) {
      _pendingSaves.add(notification);
    }
  }

  @override
  Future<List<AppNotification>> getAllNotifications() async {
    _notifications.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return List.from(_notifications);
  }

  @override
  Future<int> getUnreadNotificationCount() async {
    return _notifications.where((n) => !n.isRead).length;
  }

  @override
  Future<void> markNotificationAsRead(String id) async {
    final idx = _notifications.indexWhere((n) => n.id == id);
    if (idx >= 0) {
      _notifications[idx] = _notifications[idx].copyWith(isRead: true);
      final saved = await FirebaseService.saveNotification(_notifications[idx]);
      if (!saved) {
        _pendingSaves.add(_notifications[idx]);
      }
    }
  }

  @override
  Future<void> markAllNotificationsAsRead() async {
    for (int i = 0; i < _notifications.length; i++) {
      _notifications[i] = _notifications[i].copyWith(isRead: true);
      final saved = await FirebaseService.saveNotification(_notifications[i]);
      if (!saved) {
        _pendingSaves.add(_notifications[i]);
      }
    }
  }

  @override
  Future<void> deleteNotification(String id) async {
    _notifications.removeWhere((n) => n.id == id);
    await FirebaseService.deleteNotification(id);
  }

  @override
  Future<void> deleteAllNotifications() async {
    _notifications.clear();
    await FirebaseService.deleteAllNotifications();
  }

  // === PRODUCTS ===
  final List<Product> _products = [];

  @override
  Future<void> insertProduct(Product product) async {
    _products.removeWhere((p) => p.id == product.id);
    _products.add(product);
    await FirebaseService.saveProduct(product);
  }

  @override
  Future<List<Product>> getAllProducts() async {
    return List.from(_products);
  }

  @override
  Future<void> deleteProduct(String id) async {
    _products.removeWhere((p) => p.id == id);
    await FirebaseService.deleteProduct(id);
  }

  @override
  Future<void> updateProduct(Product product) async {
    _products.removeWhere((p) => p.id == product.id);
    _products.add(product);
    await FirebaseService.saveProduct(product);
  }

  // === PRODUCT GROUPS ===
  final List<ProductGroup> _groups = [];

  @override
  Future<void> insertProductGroup(ProductGroup group) async {
    _groups.removeWhere((g) => g.id == group.id);
    _groups.add(group);
    await FirebaseService.saveProductGroup(group);
  }

  @override
  Future<List<ProductGroup>> getAllProductGroups() async {
    return List.from(_groups);
  }

  @override
  Future<void> deleteProductGroup(String id) async {
    for (int i = 0; i < _products.length; i++) {
      if (_products[i].groupId == id) {
        _products[i] = _products[i].copyWith(clearGroupId: true);
        await FirebaseService.saveProduct(_products[i]);
      }
    }
    _groups.removeWhere((g) => g.id == id);
    await FirebaseService.deleteProductGroup(id);
  }

  @override
  Future<void> updateProductGroup(ProductGroup group) async {
    _groups.removeWhere((g) => g.id == group.id);
    _groups.add(group);
    await FirebaseService.saveProductGroup(group);
  }

  // === GOALS ===
  final List<Goal> _goals = [];

  @override
  Future<void> insertGoal(Goal goal) async {
    _goals.removeWhere((g) => g.id == goal.id);
    _goals.add(goal);
    await FirebaseService.saveGoal(goal);
  }

  @override
  Future<List<Goal>> getAllGoals() async {
    return List.from(_goals);
  }

  @override
  Future<Goal?> getActiveGoal() async {
    try {
      return _goals.firstWhere((g) => g.isActive);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> deleteGoal(String id) async {
    _goals.removeWhere((g) => g.id == id);
    await FirebaseService.deleteGoal(id);
  }

  @override
  Future<void> updateGoal(Goal goal) async {
    _goals.removeWhere((g) => g.id == goal.id);
    _goals.add(goal);
    await FirebaseService.saveGoal(goal);
  }

  @override
  Future<void> setActiveGoal(String goalId) async {
    for (int i = 0; i < _goals.length; i++) {
      if (_goals[i].id == goalId) {
        _goals[i] = _goals[i].copyWith(isActive: true);
      } else {
        _goals[i] = _goals[i].copyWith(isActive: false);
      }
      await FirebaseService.saveGoal(_goals[i]);
    }
  }

  // === SUBCATEGORIES ===
  final List<Subcategory> _subcategories = [];

  @override
  Future<void> insertSubcategory(Subcategory subcategory) async {
    _subcategories.removeWhere((s) => s.id == subcategory.id);
    _subcategories.add(subcategory);
    await FirebaseService.saveSubcategory(subcategory);
  }

  @override
  Future<List<Subcategory>> getSubcategories(String categoryId) async {
    return _subcategories.where((s) => s.categoryId == categoryId).toList();
  }

  @override
  Future<void> deleteSubcategory(String id) async {
    _subcategories.removeWhere((s) => s.id == id);
    await FirebaseService.deleteSubcategory(id);
  }

  // === REDISTRIBUTION SETTINGS ===

  @override
  Future<int> getGlobalRedistributionDay() async => _globalRedistributionDay;

  @override
  Future<void> setGlobalRedistributionDay(int day) async {
    _globalRedistributionDay = day;
    await FirebaseService.saveGlobalRedistributionDay(day);
  }

  @override
  Future<bool> getRedistributionEnabled() async => _redistributionEnabled;

  @override
  Future<void> setRedistributionEnabled(bool enabled) async {
    _redistributionEnabled = enabled;
    await FirebaseService.saveRedistributionEnabled(enabled);
  }

  @override
  Future<bool> getAutoRedistributionEnabled() async => _autoRedistributionEnabled;

  @override
  Future<void> setAutoRedistributionEnabled(bool enabled) async {
    _autoRedistributionEnabled = enabled;
    await FirebaseService.saveAutoRedistributionEnabled(enabled);
  }

  @override
  Future<void> insertRedistributionConfig(String categoryName, RedistributionConfig config) async {
    _redistributionConfigs[categoryName] = config;
    await FirebaseService.saveRedistributionConfig(categoryName, config);
  }

  @override
  Future<Map<String, RedistributionConfig>> getRedistributionConfigs() async => Map.from(_redistributionConfigs);

  @override
  Future<void> deleteRedistributionConfig(String categoryName) async {
    _redistributionConfigs.remove(categoryName);
    await FirebaseService.deleteRedistributionConfig(categoryName);
  }

  // === REDISTRIBUTION PRESETS ===

  @override
  Future<void> insertRedistributionPreset(RedistributionPreset preset) async {
    _redistributionPresets.removeWhere((p) => p.id == preset.id);
    _redistributionPresets.add(preset);
    await FirebaseService.saveRedistributionPreset(preset);
  }

  @override
  Future<List<RedistributionPreset>> getRedistributionPresets() async => List.from(_redistributionPresets);

  @override
  Future<void> deleteRedistributionPreset(String presetId) async {
    _redistributionPresets.removeWhere((p) => p.id == presetId);
    await FirebaseService.deleteRedistributionPreset(presetId);
  }

  // === BUDGETS ===
  final List<Budget> _budgets = [];

  // === REDISTRIBUTION ===
  int _globalRedistributionDay = 1;
  bool _redistributionEnabled = true;
  bool _autoRedistributionEnabled = true; // When false, only manual recalculation triggers redistribution

  // === BALANCE ADJUSTMENTS (manual corrections, don't affect distributions) ===
  double _cashAdjustment = 0;
  double _bankAdjustment = 0;
  double _savingsAdjustment = 0;
  final Map<String, RedistributionConfig> _redistributionConfigs = {};
  final List<RedistributionPreset> _redistributionPresets = [];
  final List<CategoryModel> _categories = [];
  final Set<String> _tags = {};

  @override
  Future<void> insertBudget(Budget budget) async {
    _budgets.removeWhere((b) => b.id == budget.id);
    _budgets.add(budget);
    await FirebaseService.saveBudget(budget);
  }

  @override
  Future<List<Budget>> getBudgetsByMonth(int month, int year) async {
    return _budgets.where((b) => b.month == month && b.year == year).toList();
  }

  @override
  Future<Budget?> getBudgetByCategory(int month, int year, String category) async {
    try {
      return _budgets.firstWhere((b) => b.month == month && b.year == year && b.category == category);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> updateBudgetSpent(int month, int year, String category, double spent) async {
    final idx = _budgets.indexWhere((b) => b.month == month && b.year == year && b.category == category);
    if (idx >= 0) {
      _budgets[idx] = _budgets[idx].copyWith(spentAmount: spent);
      await FirebaseService.saveBudget(_budgets[idx]);
    }
  }

  @override
  Future<void> deleteBudget(String id) async {
    _budgets.removeWhere((b) => b.id == id);
    await FirebaseService.deleteBudget(id);
  }

  @override
  Future<void> updateBudget(Budget budget) async {
    _budgets.removeWhere((b) => b.id == budget.id);
    _budgets.add(budget);
    await FirebaseService.saveBudget(budget);
  }

  // === CATEGORIES ===

  @override
  Future<void> insertCategory(CategoryModel category) async {
    _categories.removeWhere((c) => c.id == category.id);
    _categories.add(category);
    await FirebaseService.saveCategory(category);
  }

  @override
  Future<List<CategoryModel>> getAllCategories() async {
    if (_categories.isEmpty) {
      try {
        final cats = await FirebaseService.loadCategories();
        _categories.addAll(cats);
      } catch (_) {}
    }
    return List<CategoryModel>.from(_categories);
  }

  @override
  Future<void> updateCategory(CategoryModel category) async {
    final idx = _categories.indexWhere((c) => c.id == category.id);
    if (idx >= 0) {
      _categories[idx] = category;
      await FirebaseService.saveCategory(category);
    }
  }

  @override
  Future<void> deleteCategory(String id) async {
    _categories.removeWhere((c) => c.id == id);
    await FirebaseService.deleteCategory(id);
  }

  @override
  Future<CategoryModel?> getCategoryByName(String name) async {
    if (_categories.isEmpty) {
      try {
        final cats = await FirebaseService.loadCategories();
        _categories.addAll(cats);
      } catch (_) {}
    }
    try {
      return _categories.firstWhere((c) => c.name == name);
    } catch (_) {
      return null;
    }
  }

  // === TAGS ===
  @override
  Future<List<String>> getAllTags() async {
    _tags.clear();
    for (final e in _expenses) {
      _tags.addAll(e.tags);
    }
    return _tags.toList()..sort();
  }

  @override
  Future<void> addTag(String tag) async {
    _tags.add(tag);
    await FirebaseService.saveTag(tag);
  }

  @override
  Future<void> removeTag(String tag) async {
    _tags.remove(tag);
    await FirebaseService.deleteTag(tag);
  }

  // === SEARCH ===
  @override
  Future<List<Expense>> searchExpenses(String query) async {
    final q = query.toLowerCase();
    return _expenses.where((e) {
      if (e.description?.toLowerCase().contains(q) == true) return true;
      if (e.category.toLowerCase().contains(q)) return true;
      if (e.subcategory.toLowerCase().contains(q)) return true;
      if (e.amount.toString().contains(q)) return true;
      if (e.tags.any((t) => t.toLowerCase().contains(q))) return true;
      if (e.recurringName?.toLowerCase().contains(q) == true) return true;
      return false;
    }).toList();
  }

  @override
  Future<List<DailyIncome>> searchIncomes(String query) async {
    final q = query.toLowerCase();
    return _incomes.where((i) {
      if (i.notes?.toLowerCase().contains(q) == true) return true;
      if (i.type.toLowerCase().contains(q)) return true;
      if (i.totalAmount.toString().contains(q)) return true;
      return false;
    }).toList();
  }

  // === DELETE ALL DATA ===
  @override
  Future<void> deleteAllData() async {
    _incomes.clear();
    _expenses.clear();
    _products.clear();
    _groups.clear();
    _distributions.clear();
    _goals.clear();
    _notifications.clear();
    _budgets.clear();
    _categories.clear();
    _tags.clear();
    _globalRedistributionDay = 1;
    _redistributionEnabled = true;
    _redistributionConfigs.clear();
    _redistributionPresets.clear();
    await FirebaseService.deleteAllUserData();
  }

  // === LOAD FROM FIREBASE ===
  Future<void> loadAllFromFirebase() async {
    _incomes.clear();
    _expenses.clear();
    _products.clear();
    _groups.clear();
    _distributions.clear();
    _goals.clear();
    _notifications.clear();
    _budgets.clear();
    _categories.clear();
    _tags.clear();

    try {
      final incomes = await FirebaseService.loadIncomes();
      _incomes.addAll(incomes);
    } catch (_) {}

    try {
      final expenses = await FirebaseService.loadExpenses();
      _expenses.addAll(expenses);
      for (final e in _expenses) {
        _tags.addAll(e.tags);
      }
    } catch (_) {}

    try {
      final products = await FirebaseService.loadProducts();
      _products.addAll(products);
    } catch (_) {}

    try {
      final groups = await FirebaseService.loadProductGroups();
      _groups.addAll(groups);
    } catch (_) {}

    try {
      final dists = await FirebaseService.loadDistributions();
      _distributions.addAll(dists);
    } catch (_) {}

    try {
      final goals = await FirebaseService.loadGoals();
      _goals.addAll(goals);
    } catch (_) {}

    try {
      final notifs = await FirebaseService.loadNotifications();
      _notifications.addAll(notifs);
    } catch (_) {}

    try {
      final budgets = await FirebaseService.loadBudgets();
      _budgets.addAll(budgets);
    } catch (_) {}

    try {
      final cats = await FirebaseService.loadCategories();
      _categories.addAll(cats);
    } catch (_) {}

    if (_categories.isEmpty) {
      for (final cat in CategoryModel.defaultCategories) {
        _categories.add(cat);
      }
      for (final cat in _categories) {
        await FirebaseService.saveCategory(cat);
      }
    }

    try {
      _globalRedistributionDay = await FirebaseService.loadGlobalRedistributionDay();
      _redistributionEnabled = await FirebaseService.loadRedistributionEnabled();
      _autoRedistributionEnabled = await FirebaseService.loadAutoRedistributionEnabled();
      _redistributionConfigs.clear();
      _redistributionConfigs.addAll(await FirebaseService.loadRedistributionConfigs());
      _redistributionPresets.clear();
      _redistributionPresets.addAll(await FirebaseService.loadRedistributionPresets());
    } catch (_) {}

    // Load balance adjustments
    try {
      final adj = await FirebaseService.loadBalanceAdjustments();
      _cashAdjustment = adj['cash'] ?? 0;
      _bankAdjustment = adj['bank'] ?? 0;
      _savingsAdjustment = adj['savings'] ?? 0;
    } catch (_) {}

    try {
      await NotificationService.instance.checkAndGenerateNotifications();
    } catch (_) {}

    try {
      await PaymentReminderService.instance.checkAndScheduleReminders();
    } catch (_) {}

    try {
      await autoGenerateRecurring();
      await autoRedistributeIfNeeded();
    } catch (_) {}

    // Retry any pending saves that failed earlier
    if (_pendingSaves.isNotEmpty) {
      try {
        await _retryPendingSaves();
      } catch (_) {}
    }
  }

  /// Recalculate spentAmount for current distribution from actual expenses.
  /// Can be called with a custom date range (last 30 days) or defaults to current month.
  Future<void> recalculateDistributionSpent({DateTime? from, DateTime? to}) async {
    final now = DateTime.now();
    final month = now.month;
    final year = now.year;

    var dist = await getDistribution(month, year);
    if (dist == null) return;

    // Get expenses — use all by default
    List<Expense> expenses;
    if (from != null && to != null) {
      expenses = await getExpenseListByDateRange(from, to);
    } else {
      expenses = await getAllExpenses();
    }

    // Recalculate per-category spent
    final updatedCategories = dist.categories.map((cat) {
      if (cat.isAutomatic) {
        // Ahorro: Banco→Ahorro expenses count in distribution
        // Gastar de Ahorro is excluded (handled by isAhorroTransfer skip in loop below)
        double ahorroIn = 0;
        for (final exp in expenses) {
          if (exp.category != 'Ahorro') continue;
          final isBankToAhorro = exp.description != null && exp.description!.startsWith('Ahorro:');
          if (isBankToAhorro) {
            ahorroIn += exp.amount;
          }
        }
        return cat.copyWith(spentAmount: ahorroIn);
      }
      double spent = 0;
      for (final exp in expenses) {
        if (exp.isTransfer) continue;
        if (exp.category == 'Cajero') continue;
        if (exp.isAhorroTransfer) continue;
        if (exp.category == cat.name ||
            (exp.isRecurring && exp.recurringName == cat.name)) {
          spent += exp.amount;
        }
      }
      return cat.copyWith(spentAmount: spent);
    }).toList();

    final updatedDist = dist.copyWith(categories: updatedCategories);
    await insertDistribution(updatedDist);
  }

  Future<void> autoRedistributeIfNeeded() async {
    // If auto redistribution is disabled, only manual recalculation runs
    if (!_autoRedistributionEnabled) return;

    final now = DateTime.now();
    final today = now.day;
    final currentMonth = now.month;
    final currentYear = now.year;
    final x = _globalRedistributionDay;

    // Period only starts on redistribution day. Before that, previous period is active.
    if (today < x) return;

    final prevMonth = currentMonth == 1 ? 12 : currentMonth - 1;
    final prevYear = currentMonth == 1 ? currentYear - 1 : currentYear;

    // Calculate actual income from previous period: [day x prevMonth, day x-1 currentMonth]
    final prevPeriodStart = DateTime(prevYear, prevMonth, x);
    final prevPeriodEnd = DateTime(currentYear, currentMonth, x - 1);
    final prevPeriodIncome = await getIncomesByDateRange(prevPeriodStart, prevPeriodEnd);

    final prevDist = await getDistribution(prevMonth, prevYear);

    // Calculate redistribution from previous period
    final Map<String, double> redistributionByTarget = {};
    final List<int> appliedPrevIndices = [];
    final List<DistributionCategory> prevCategories = prevDist != null
        ? List<DistributionCategory>.from(prevDist.categories)
        : [];

    if (prevDist != null) {
      // Idempotency: skip if already redistributed
      bool alreadyApplied = prevDist.categories
          .where((c) => !c.isAutomatic)
          .every((c) => c.redistributionApplied);

      if (!alreadyApplied) {
        for (int pi = 0; pi < prevCategories.length; pi++) {
          final prevCat = prevCategories[pi];
          if (prevCat.redistributionApplied) continue;
          if (!prevCat.isEnabled && !prevCat.isAutomatic) continue;

          final unspent = prevDist.getCategoryUnspentBase(prevCat);
          if (unspent <= 0) continue;

          // Determine redistribution behavior
          final config = _redistributionConfigs[prevCat.name];

          if (_redistributionEnabled &&
              config != null &&
              config.redistributionPercentages.isNotEmpty) {
            // Custom redistribution config: split per percentages
            for (final entry in config.redistributionPercentages.entries) {
              final amount = unspent * entry.value / 100;
              redistributionByTarget[entry.key] =
                  (redistributionByTarget[entry.key] ?? 0) + amount;
            }
          } else if (_redistributionEnabled &&
              prevCat.redistributionPercentages.isNotEmpty &&
              prevCat.redistributionPercentages.length > 1) {
            // Category-level percentages (multiple targets): split
            for (final entry in prevCat.redistributionPercentages.entries) {
              final amount = unspent * entry.value / 100;
              redistributionByTarget[entry.key] =
                  (redistributionByTarget[entry.key] ?? 0) + amount;
            }
          } else {
            // Default: 100% carry-over to same category (redistribution off or no config)
            redistributionByTarget[prevCat.name] =
                (redistributionByTarget[prevCat.name] ?? 0) + unspent;
          }

          appliedPrevIndices.add(pi);
        }
      }
    }

    // Create or update current period distribution
    var currentDist = await getDistribution(currentMonth, currentYear);
    final isManualPeriod = currentDist != null &&
        currentDist.periodStartDate != null &&
        currentDist.periodStartDate!.day != x;

    if (currentDist == null) {
      // No distribution exists: create automatic one with period income
      List<DistributionCategory> newCategories;
      if (prevDist != null) {
        newCategories = prevDist.userCategories.map((cat) => DistributionCategory(
              name: cat.name,
              fixedAmount: cat.fixedAmount,
              percentage: cat.percentage,
              isFixed: cat.isFixed,
              spentAmount: 0,
              isAutomatic: false,
              isEnabled: cat.isEnabled,
              redistributionPercentages: cat.redistributionPercentages,
            )).toList();
      } else {
        newCategories = [];
      }
      newCategories.add(DistributionCategory(
        name: 'Ahorro',
        isFixed: true,
        isAutomatic: true,
      ));

      currentDist = SavingsDistribution(
        id: '$currentYear-$currentMonth',
        month: currentMonth,
        year: currentYear,
        monthlyIncome: prevPeriodIncome,
        categories: newCategories,
        periodStartDate: DateTime(currentYear, currentMonth, x),
      );
      await insertDistribution(currentDist);
    } else if (isManualPeriod) {
      // Manual period (created by resetAndRecalculateFromNow): DON'T overwrite monthlyIncome
      // Just ensure periodStartDate has correct year/month (keep the day as-is)
      if (currentDist.periodStartDate == null ||
          currentDist.periodStartDate!.year != currentYear ||
          currentDist.periodStartDate!.month != currentMonth) {
        currentDist = currentDist.copyWith(
          periodStartDate: DateTime(currentYear, currentMonth, currentDist.periodStartDate!.day),
        );
        await insertDistribution(currentDist);
      }
      // Recalculate spent amounts for the manual period
      await recalculateDistributionSpent();
    } else if (currentDist.periodStartDate == null ||
        currentDist.periodStartDate!.year != currentYear ||
        currentDist.periodStartDate!.month != currentMonth ||
        currentDist.periodStartDate!.day != x ||
        currentDist.monthlyIncome != prevPeriodIncome) {
      // Automatic period (periodStartDate == day x): fix periodStartDate AND monthlyIncome
      currentDist = currentDist.copyWith(
        periodStartDate: DateTime(currentYear, currentMonth, x),
        monthlyIncome: prevPeriodIncome,
      );
      await insertDistribution(currentDist);
    }

    // Apply redistribution to current period categories
    if (prevDist != null && appliedPrevIndices.isNotEmpty) {
      final currentCategories = List<DistributionCategory>.from(currentDist.categories);

      for (final entry in redistributionByTarget.entries) {
        final idx = currentCategories.indexWhere((c) => c.name == entry.key);
        if (idx >= 0) {
          final old = currentCategories[idx];
          currentCategories[idx] = old.copyWith(
            totalRedistributionReceived: old.totalRedistributionReceived + entry.value,
          );
        }
      }

      for (final pi in appliedPrevIndices) {
        prevCategories[pi] = prevCategories[pi].copyWith(redistributionApplied: true);
      }

      final updatedPrevDist = prevDist.copyWith(categories: prevCategories);
      final updatedCurrentDist = currentDist.copyWith(categories: currentCategories);

      await insertDistribution(updatedCurrentDist);
      await updateDistribution(updatedPrevDist);
    }
  }

  @override
  Future<void> manualRecalculate() async {
    final now = DateTime.now();
    final currentMonth = now.month;
    final currentYear = now.year;

    // Find the last period that had redistribution applied
    // Start from current month and go backwards
    int searchMonth = currentMonth;
    int searchYear = currentYear;
    SavingsDistribution? lastRedistributedDist;
    int lastRedistributedMonth = 0;
    int lastRedistributedYear = 0;

    for (int i = 0; i < 12; i++) {
      final dist = await getDistribution(searchMonth, searchYear);
      if (dist != null) {
        // Check if this distribution has redistribution applied
        bool hasRedistribution = dist.categories.any((c) => c.totalRedistributionReceived > 0);
        if (hasRedistribution) {
          lastRedistributedDist = dist;
          lastRedistributedMonth = searchMonth;
          lastRedistributedYear = searchYear;
          break;
        }
      }
      // Go to previous month
      searchMonth--;
      if (searchMonth == 0) {
        searchMonth = 12;
        searchYear--;
      }
    }

    // If no redistributed period found, use the most recent period with a periodStartDate
    if (lastRedistributedDist == null) {
      searchMonth = currentMonth;
      searchYear = currentYear;
      for (int i = 0; i < 12; i++) {
        final dist = await getDistribution(searchMonth, searchYear);
        if (dist != null && dist.periodStartDate != null) {
          lastRedistributedDist = dist;
          lastRedistributedMonth = searchMonth;
          lastRedistributedYear = searchYear;
          break;
        }
        searchMonth--;
        if (searchMonth == 0) {
          searchMonth = 12;
          searchYear--;
        }
      }
    }

    if (lastRedistributedDist == null) {
      // No previous distribution found, just run normal redistribution
      await autoRedistributeIfNeeded();
      return;
    }

    // Last period ended at its periodStartDate + 1 month - 1 day (day x-1)
    // But if that's in the future, use the actual periodStartDate of next period if exists,
    // otherwise use now
    DateTime lastPeriodEnd;
    final nextPeriodStart = DateTime(lastRedistributedYear, lastRedistributedMonth + 1, 1);
    final nextDist = await getDistribution(nextPeriodStart.month, nextPeriodStart.year);
    if (nextDist != null && nextDist.periodStartDate != null) {
      // Next period exists, so last period ended at next period's start - 1 day
      lastPeriodEnd = nextDist.periodStartDate!.subtract(const Duration(days: 1));
    } else {
      // No next period: last period ended at day x-1 of next month (the theoretical end)
      // But if that's after now, clamp to now
      final theoreticalEnd = DateTime(lastRedistributedYear, lastRedistributedMonth + 1, _globalRedistributionDay - 1);
      lastPeriodEnd = theoreticalEnd.isAfter(now) ? now : theoreticalEnd;
    }

    // Income from end of last redistributed period to NOW (the manual cut point)
    final periodIncome = await getIncomesByDateRange(lastPeriodEnd, now);

    // Create NEW period starting NOW (not day x)
    // The key is now based on current year/month but periodStartDate = now
    var currentDist = await getDistribution(currentMonth, currentYear);
    if (currentDist == null) {
      List<DistributionCategory> newCategories;
      if (lastRedistributedDist != null) {
        newCategories = lastRedistributedDist.userCategories.map((cat) => DistributionCategory(
              name: cat.name,
              fixedAmount: cat.fixedAmount,
              percentage: cat.percentage,
              isFixed: cat.isFixed,
              spentAmount: 0,
              isAutomatic: false,
              isEnabled: cat.isEnabled,
              redistributionPercentages: cat.redistributionPercentages,
            )).toList();
      } else {
        newCategories = [];
      }
      newCategories.add(DistributionCategory(
        name: 'Ahorro',
        isFixed: true,
        isAutomatic: true,
      ));

      currentDist = SavingsDistribution(
        id: '$currentYear-$currentMonth',
        month: currentMonth,
        year: currentYear,
        monthlyIncome: periodIncome,
        categories: newCategories,
        periodStartDate: now, // Manual cut: period starts NOW
      );
      await insertDistribution(currentDist);
    } else {
      // Update existing distribution: new income, new period start = NOW
      currentDist = currentDist.copyWith(
        monthlyIncome: periodIncome,
        periodStartDate: now, // Manual cut: period starts NOW
      );
      await insertDistribution(currentDist);
    }

    // Calculate redistribution from last redistributed period to now
    final lastCategories = List<DistributionCategory>.from(lastRedistributedDist.categories);
    final Map<String, double> redistributionByTarget = {};
    final List<int> appliedIndices = [];

    for (int pi = 0; pi < lastCategories.length; pi++) {
      final cat = lastCategories[pi];
      if (cat.redistributionApplied) continue;
      if (!cat.isEnabled && !cat.isAutomatic) continue;

      final unspent = lastRedistributedDist.getCategoryUnspentBase(cat);
      if (unspent <= 0) continue;

      final config = _redistributionConfigs[cat.name];

      if (_redistributionEnabled &&
          config != null &&
          config.redistributionPercentages.isNotEmpty) {
        for (final entry in config.redistributionPercentages.entries) {
          final amount = unspent * entry.value / 100;
          redistributionByTarget[entry.key] =
              (redistributionByTarget[entry.key] ?? 0) + amount;
        }
      } else if (_redistributionEnabled &&
          cat.redistributionPercentages.isNotEmpty &&
          cat.redistributionPercentages.length > 1) {
        for (final entry in cat.redistributionPercentages.entries) {
          final amount = unspent * entry.value / 100;
          redistributionByTarget[entry.key] =
              (redistributionByTarget[entry.key] ?? 0) + amount;
        }
      } else {
        // Default: 100% carry-over to same category
        redistributionByTarget[cat.name] =
            (redistributionByTarget[cat.name] ?? 0) + unspent;
      }

      appliedIndices.add(pi);
    }

    // Apply redistribution to current period
    final currentCategories = List<DistributionCategory>.from(currentDist.categories);
    for (final entry in redistributionByTarget.entries) {
      final idx = currentCategories.indexWhere((c) => c.name == entry.key);
      if (idx >= 0) {
        final old = currentCategories[idx];
        currentCategories[idx] = old.copyWith(
          totalRedistributionReceived: old.totalRedistributionReceived + entry.value,
        );
      }
    }

    // Mark previous period as redistributed
    for (final pi in appliedIndices) {
      lastCategories[pi] = lastCategories[pi].copyWith(redistributionApplied: true);
    }

    final updatedPrevDist = lastRedistributedDist.copyWith(categories: lastCategories);
    final updatedCurrentDist = currentDist.copyWith(categories: currentCategories);

    await insertDistribution(updatedCurrentDist);
    await updateDistribution(updatedPrevDist);

    // Notify UI
    RedistributionNotifier.instance.notify();
  }

  @override
  Future<void> autoGenerateRecurring() async {
    final now = DateTime.now();
    final currentMonth = now.month;
    final currentYear = now.year;

    final recurringIncomes = _incomes.where((i) => i.isRecurring).toList();
    for (final income in recurringIncomes) {
      final alreadyExists = _incomes.any((i) =>
          i.isRecurring &&
          i.recurringName == income.recurringName &&
          i.date.month == currentMonth &&
          i.date.year == currentYear &&
          i.id != income.id);
      if (!alreadyExists) {
        final safeDay = income.date.day.clamp(1, _daysInMonth(currentYear, currentMonth));
        final newIncome = DailyIncome(
          id: const Uuid().v4(),
          date: DateTime(currentYear, currentMonth, safeDay),
          totalAmount: income.totalAmount,
          notes: income.notes,
          type: income.type,
          isRecurring: true,
          recurringName: income.recurringName,
          isCash: income.isCash,
        );
        await insertIncome(newIncome);
      }
    }

    final recurringExpenses = _expenses.where((e) => e.isRecurring).toList();
    for (final expense in recurringExpenses) {
      final alreadyExists = _expenses.any((e) =>
          e.isRecurring &&
          e.recurringName == expense.recurringName &&
          e.date.month == currentMonth &&
          e.date.year == currentYear &&
          e.id != expense.id);
      if (!alreadyExists) {
        final safeDay = expense.date.day.clamp(1, _daysInMonth(currentYear, currentMonth));
        final newExpense = Expense(
          id: const Uuid().v4(),
          amount: expense.amount,
          category: expense.category,
          subcategory: expense.subcategory,
          date: DateTime(currentYear, currentMonth, safeDay),
          description: expense.description,
          isRecurring: true,
          recurringName: expense.recurringName,
          isCash: expense.isCash,
        );
        await insertExpense(newExpense);
      }
    }
  }

  int _daysInMonth(int year, int month) {
    if (month == 2) {
      if (year % 4 == 0 && (year % 100 != 0 || year % 400 == 0)) return 29;
      return 28;
    }
    if ([1, 3, 5, 7, 8, 10, 12].contains(month)) return 31;
    return 30;
  }
}
