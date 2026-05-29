import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'dart:math' as math;
import 'package:intl/intl.dart';

class SpendingInsightsScreen extends StatefulWidget {
  final List<Map<String, String>> expenses;

  const SpendingInsightsScreen({Key? key, required this.expenses})
    : super(key: key);

  @override
  State<SpendingInsightsScreen> createState() => _SpendingInsightsScreenState();
}

class _SpendingInsightsScreenState extends State<SpendingInsightsScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _animation;
  int _selectedCategoryIndex = -1;
  bool _showBarChart = false;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _animation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOutCubic,
    );
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Map<String, double> _getCategoryTotals() {
    Map<String, double> categoryTotals = {};

    for (var expense in widget.expenses) {
      String category = expense['category']!;
      double amount = double.tryParse(expense['expense']!) ?? 0;

      if (amount <= 0) continue; // skip invalid/zero entries

      if (categoryTotals.containsKey(category)) {
        categoryTotals[category] = categoryTotals[category]! + amount;
      } else {
        categoryTotals[category] = amount;
      }
    }

    return categoryTotals;
  }

  double _getTotalExpense() {
    final totals = _getCategoryTotals();
    return totals.values.fold(0, (sum, amount) => sum + amount);
  }

  List<PieChartSectionData> _getChartSections() {
    final categoryTotals = _getCategoryTotals();

    if (categoryTotals.isEmpty) return [];

    List<Color> sectionColors = [
      const Color(0xFF3366FF), // Blue
      const Color(0xFFFF5252), // Red
      const Color(0xFF4CAF50), // Green
      const Color(0xFFFF9800), // Orange
      const Color(0xFF9C27B0), // Purple
      const Color(0xFFFFEB3B), // Yellow
      const Color(0xFF00BCD4), // Cyan
      const Color(0xFFE91E63), // Pink
    ];

    int colorIndex = 0;
    final List<MapEntry<String, double>> sortedEntries =
        categoryTotals.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));

    return sortedEntries.asMap().entries.map((entry) {
      final int idx = entry.key;
      final MapEntry<String, double> categoryEntry = entry.value;
      final sectionColor = sectionColors[colorIndex % sectionColors.length];
      colorIndex++;

      final bool isSelected = idx == _selectedCategoryIndex;
      final double fontSize = isSelected ? 14.0 : 12.0;
      final double radius = isSelected ? 80.0 : 70.0;

      return PieChartSectionData(
        color: sectionColor,
        value: categoryEntry.value,
        title:
            isSelected
                ? '${categoryEntry.key}\n₹${categoryEntry.value.toStringAsFixed(0)}'
                : '',
        radius: radius * _animation.value,
        titleStyle: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
        badgeWidget:
            isSelected
                ? _Badge(categoryEntry.key, size: 40, borderColor: sectionColor)
                : null,
        badgePositionPercentageOffset: 1.1,
      );
    }).toList();
  }

  List<BarChartGroupData> _getBarGroups() {
    final categoryTotals = _getCategoryTotals();

    if (categoryTotals.isEmpty) return [];

    List<Color> barColors = [
      const Color(0xFF3366FF), // Blue
      const Color(0xFFFF5252), // Red
      const Color(0xFF4CAF50), // Green
      const Color(0xFFFF9800), // Orange
      const Color(0xFF9C27B0), // Purple
      const Color(0xFFFFEB3B), // Yellow
      const Color(0xFF00BCD4), // Cyan
      const Color(0xFFE91E63), // Pink
    ];

    final List<MapEntry<String, double>> sortedEntries =
        categoryTotals.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));

    return sortedEntries.asMap().entries.map((entry) {
      final int idx = entry.key;
      final MapEntry<String, double> categoryEntry = entry.value;

      return BarChartGroupData(
        x: idx,
        barRods: [
          BarChartRodData(
            toY: categoryEntry.value * _animation.value,
            color: barColors[idx % barColors.length],
            width: 22,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(4),
              topRight: Radius.circular(4),
            ),
          ),
        ],
      );
    }).toList();
  }

  Widget _buildLegend() {
    final categoryTotals = _getCategoryTotals();
    final total = _getTotalExpense();

    if (categoryTotals.isEmpty) return Container();

    List<Color> sectionColors = [
      const Color(0xFF3366FF), // Blue
      const Color(0xFFFF5252), // Red
      const Color(0xFF4CAF50), // Green
      const Color(0xFFFF9800), // Orange
      const Color(0xFF9C27B0), // Purple
      const Color(0xFFFFEB3B), // Yellow
      const Color(0xFF00BCD4), // Cyan
      const Color(0xFFE91E63), // Pink
    ];

    int colorIndex = 0;
    final List<MapEntry<String, double>> sortedEntries =
        categoryTotals.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));

    return Column(
      children: [
        const Divider(),
        FadeTransition(
          opacity: _animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.3),
              end: Offset.zero,
            ).animate(_animation),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 16.0,
                vertical: 8.0,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Category Breakdown',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    'Total: ₹${total.toStringAsFixed(0)}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: sortedEntries.length,
            itemBuilder: (context, index) {
              final entry = sortedEntries[index];
              final sectionColor =
                  sectionColors[colorIndex % sectionColors.length];
              colorIndex++;

              final percentage = (entry.value / total * 100).toStringAsFixed(1);

              return FadeTransition(
                opacity: _animation,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: Offset(0, 0.2 * (index + 1)),
                    end: Offset.zero,
                  ).animate(_animation),
                  child: ListTile(
                    leading: Container(
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        color: sectionColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    title: Text(
                      entry.key,
                      style: const TextStyle(fontWeight: FontWeight.w500),
                    ),
                    trailing: Text(
                      '₹${entry.value.toStringAsFixed(0)} ($percentage%)',
                      style: const TextStyle(fontWeight: FontWeight.w500),
                    ),
                    onTap: () {
                      setState(() {
                        _selectedCategoryIndex = index;
                      });
                    },
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryCard() {
    final total = _getTotalExpense();
    final currencyFormat = NumberFormat.currency(symbol: '₹', decimalDigits: 0);

    return FadeTransition(
      opacity: _animation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, -0.3),
          end: Offset.zero,
        ).animate(_animation),
        child: Card(
          elevation: 4,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                Text(
                  'Total Spending',
                  style: TextStyle(fontSize: 16, color: Colors.grey[700]),
                ),
                const SizedBox(height: 8),
                Text(
                  currencyFormat.format(total),
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${widget.expenses.length} transactions',
                  style: TextStyle(color: Colors.grey[600]),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPieChart() {
    return FadeTransition(
      opacity: _animation,
      child: PieChart(
        PieChartData(
          sections: _getChartSections(),
          centerSpaceRadius: 40,
          sectionsSpace: 2,
          pieTouchData: PieTouchData(
            touchCallback: (FlTouchEvent event, pieTouchResponse) {
              setState(() {
                if (!event.isInterestedForInteractions ||
                    pieTouchResponse == null ||
                    pieTouchResponse.touchedSection == null) {
                  _selectedCategoryIndex = -1;
                  return;
                }
                _selectedCategoryIndex =
                    pieTouchResponse.touchedSection!.touchedSectionIndex;
              });
            },
          ),
          borderData: FlBorderData(show: false),
        ),
      ),
    );
  }

  Widget _buildBarChart() {
    final categoryTotals = _getCategoryTotals();
    final List<MapEntry<String, double>> sortedEntries =
        categoryTotals.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));

    return FadeTransition(
      opacity: _animation,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0),
        child: BarChart(
          BarChartData(
            alignment: BarChartAlignment.spaceAround,
            maxY:
                sortedEntries.isNotEmpty
                    ? sortedEntries.first.value * 1.2
                    : 100,
            barTouchData: BarTouchData(
              enabled: true,
              touchTooltipData: BarTouchTooltipData(
                tooltipBgColor: Colors.grey[800]!,
                getTooltipItem: (group, groupIndex, rod, rodIndex) {
                  return BarTooltipItem(
                    '${sortedEntries[group.x].key}\n',
                    const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                    children: [
                      TextSpan(
                        text: '₹${rod.toY.toStringAsFixed(0)}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
            titlesData: FlTitlesData(
              show: true,
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  getTitlesWidget: (value, meta) {
                    if (value < 0 || value >= sortedEntries.length) {
                      return const SizedBox();
                    }
                    final category = sortedEntries[value.toInt()].key;
                    return Padding(
                      padding: const EdgeInsets.only(top: 8.0),
                      child: Text(
                        category.length > 3
                            ? category.substring(0, 3) + '...'
                            : category,
                        style: const TextStyle(
                          color: Colors.black,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    );
                  },
                ),
              ),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 40,
                  getTitlesWidget: (value, meta) {
                    return Text(
                      '₹${value.toInt()}',
                      style: const TextStyle(
                        color: Colors.grey,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    );
                  },
                ),
              ),
              topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
              rightTitles: AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
            ),
            gridData: FlGridData(
              show: true,
              horizontalInterval:
                  sortedEntries.isNotEmpty ? sortedEntries.first.value / 5 : 20,
              drawVerticalLine: false,
              getDrawingHorizontalLine: (value) {
                return FlLine(color: Colors.grey, strokeWidth: 1);
              },
            ),
            borderData: FlBorderData(show: false),
            barGroups: _getBarGroups(),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final chartSections = _getChartSections();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Spending Insights'),
        elevation: 0,
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: Icon(_showBarChart ? Icons.pie_chart : Icons.bar_chart),
            onPressed: () {
              setState(() {
                _showBarChart = !_showBarChart;
                // Reset animation and start again
                _animationController.reset();
                _animationController.forward();
              });
            },
            tooltip: 'Switch chart type',
          ),
        ],
      ),
      body:
          chartSections.isEmpty
              ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.show_chart_outlined,
                      size: 80,
                      color: Colors.grey[400],
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'No expense data available',
                      style: TextStyle(fontSize: 18, color: Colors.grey),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.add),
                      label: const Text('Add Expenses'),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              )
              : Column(
                children: [
                  _buildSummaryCard(),
                  SizedBox(
                    height: MediaQuery.of(context).size.height * 0.35,
                    child: _showBarChart ? _buildBarChart() : _buildPieChart(),
                  ),
                  Expanded(child: _buildLegend()),
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: ElevatedButton.icon(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.arrow_back),
                      label: const Text('Back to Expenses'),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 50),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String category;
  final double size;
  final Color borderColor;

  const _Badge(this.category, {required this.size, required this.borderColor});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: borderColor, width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            spreadRadius: 1,
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Center(
        child: Text(
          category.substring(0, math.min(2, category.length)),
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: borderColor,
          ),
        ),
      ),
    );
  }
}
