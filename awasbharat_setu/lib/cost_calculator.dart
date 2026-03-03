/// CostCalculator Service
///
/// This service provides realistic construction cost estimation for Kannur, Kerala region.
///
/// Base Cost Formula for "Basic" Standard:
/// - Base rate: ₹1,000/sq.ft (covers basic structure, cement, sand, labor)
/// - This is calibrated for Kannur region pricing as of 2025
///
/// Adjustments Applied:
/// 1. Material Costs (wall, roof, floor)
/// 2. Bathroom Attachments (+₹50,000 per attached bathroom)
/// 3. Design Style Multipliers
/// 4. Floor Count Impact
///
/// Example Calculation:
/// For 3250 sq.ft, Basic standard, 1 floor, 3 attached + 1 non-attached bedrooms,
/// Laterite stone walls, Concrete roof, Marble flooring:
/// Expected Result: ~₹39.6 lakhs

class CostCalculator {
  final double area;
  final String stdLiving;
  final int floors;
  final int attachedBedrooms;
  final int nonAttachedBedrooms;
  final String designStyle;
  final String wallMaterial;
  final String roofMaterial;
  final String floorMaterial;

  CostCalculator({
    required this.area,
    required this.stdLiving,
    required this.floors,
    required this.attachedBedrooms,
    required this.nonAttachedBedrooms,
    required this.designStyle,
    required this.wallMaterial,
    required this.roofMaterial,
    required this.floorMaterial,
  });

  /// Base cost per sq.ft based on standard of living
  /// Calibrated for Kannur, Kerala region
  double _getBaseCostPerSqFt() {
    switch (stdLiving) {
      case "Basic":
        return 900.0;
      case "Economy":
        return 1200.0;
      case "Standard":
        return 1500.0;
      case "Premium":
        return 1800.0;
      case "Luxury":
        return 2200.0;
      default:
        return 1000.0;
    }
  }

  /// Calculate material cost adjustments (per sq.ft)
  Map<String, double> _getMaterialCostAdjustments() {
    Map<String, double> adjustments = {
      'wall': 0,
      'roof': 0,
      'floor': 0,
    };

    // Wall Material Adjustments
    switch (wallMaterial) {
      case "Laterite stone":
        adjustments['wall'] = 30.0; // Premium natural stone
        break;
      case "Laterite blocks":
        adjustments['wall'] = 30.0; // Modern blocks
        break;
      case "Burnt clay bricks":
        adjustments['wall'] = 0.0; // Standard, no extra cost
        break;
    }

    // Roof Material Adjustments
    switch (roofMaterial) {
      case "Concrete":
        adjustments['roof'] = 0.0; // Standard flat roof
        break;
      case "Clay Tiles":
        adjustments['roof'] = 150.0; // Traditional Kerala style
        break;
      case "GI Sheet":
        adjustments['roof'] = -50.0; // Budget option
        break;
    }

    // Floor Material Adjustments
    switch (floorMaterial) {
      case "Marble":
        adjustments['floor'] = 155.0; // Premium flooring
        break;
      case "Mosaic Tiles":
        adjustments['floor'] = 50.0; // Mid-range
        break;
      case "Ceramic Tiles":
        adjustments['floor'] = 0.0; // Standard
        break;
      case "Cement":
        adjustments['floor'] = -30.0; // Budget option
        break;
    }

    return adjustments;
  }

  /// Calculate design style multiplier
  double _getDesignStyleMultiplier() {
    switch (designStyle) {
      case "Kerala Style":
        return 1.05; // 5% increase for traditional details
      case "Contemporary":
        return 1.08; // 8% increase for modern finishes
      case "Colonial":
        return 1.12; // 12% increase for detailed architecture
      default:
        return 1.0;
    }
  }

  /// Calculate floor count impact
  /// Additional floors require stronger foundation, columns, staircase
  double _getFloorMultiplier() {
    switch (floors) {
      case 1:
        return 1.0; // Base single floor
      case 2:
        return 1.15; // 15% increase for structural requirements
      case 3:
        return 1.25; // 25% increase for additional structural work
      default:
        return 1.0;
    }
  }

  /// Calculate detailed cost breakdown
  Map<String, double> calculateDetailedCost() {
    // 1. Base construction cost
    double baseCostPerSqFt = _getBaseCostPerSqFt();
    double baseCost = area * baseCostPerSqFt;


    Map<String, double> materialAdjustments = _getMaterialCostAdjustments();
    double materialAdjustmentTotal = (materialAdjustments['wall']! +
        materialAdjustments['roof']! +
        materialAdjustments['floor']!) *
        area;

    double bathroomAdjustment = attachedBedrooms * 50000.0;

    double subtotal = baseCost + materialAdjustmentTotal + bathroomAdjustment;

    double designMultiplier = _getDesignStyleMultiplier();
    double designAdjustment = subtotal * (designMultiplier - 1.0);


    double floorMultiplier = _getFloorMultiplier();
    double floorAdjustment = (subtotal + designAdjustment) * (floorMultiplier - 1.0);

    // 7. Calculate total
    double totalCost = subtotal + designAdjustment + floorAdjustment;

    return {
      'baseCost': baseCost,
      'materialAdjustment': materialAdjustmentTotal,
      'bathroomAdjustment': bathroomAdjustment,
      'designAdjustment': designAdjustment,
      'floorAdjustment': floorAdjustment,
      'totalCost': totalCost,
    };
  }

  /// Generate human-readable cost explanation
  String generateCostExplanation() {
    double baseCostPerSqFt = _getBaseCostPerSqFt();
    Map<String, double> materialAdj = _getMaterialCostAdjustments();

    String explanation =
        "Your base construction cost is ₹${baseCostPerSqFt.toInt()}/sq.ft for '$stdLiving' standard in Kannur region. This covers foundation, walls, basic roofing, and labor.\n\n";

    // Material impacts
    if (materialAdj['wall']! > 0) {
      explanation +=
      "• $wallMaterial adds ₹${materialAdj['wall']!.toInt()}/sq.ft to wall cost. ";
      if (wallMaterial == "Laterite stone") {
        explanation +=
        "Natural laterite stone is durable and gives a traditional Kerala look.\n\n";
      } else if (wallMaterial == "Laterite blocks") {
        explanation +=
        "Laterite blocks are modern, uniform, and easier to work with than traditional bricks.\n\n";
      }
    } else {
      explanation +=
      "• You're using standard $wallMaterial, the most common choice in Kerala construction.\n\n";
    }

    if (materialAdj['roof']! > 0) {
      explanation +=
      "• $roofMaterial adds ₹${materialAdj['roof']!.toInt()}/sq.ft for roofing. ";
      if (roofMaterial == "Clay Tiles") {
        explanation +=
        "Clay tiles give your home a classic Kerala aesthetic and provide better insulation in hot weather.\n\n";
      }
    } else if (materialAdj['roof']! < 0) {
      explanation +=
      "• $roofMaterial saves ₹${materialAdj['roof']!.abs().toInt()}/sq.ft on roofing costs. It's a practical budget option.\n\n";
    } else {
      explanation +=
      "• Concrete roofing is the standard modern choice in Kerala, offering durability and flat-roof flexibility.\n\n";
    }

    if (materialAdj['floor']! > 0) {
      explanation +=
      "• $floorMaterial adds ₹${materialAdj['floor']!.toInt()}/sq.ft to flooring. ";
      if (floorMaterial == "Marble") {
        explanation +=
        "Marble flooring is premium, elegant, and increases your home's resale value significantly.\n\n";
      } else if (floorMaterial == "Mosaic Tiles") {
        explanation +=
        "Mosaic tiles offer a good balance between appearance and cost, popular in Kerala homes.\n\n";
      }
    } else if (materialAdj['floor']! < 0) {
      explanation +=
      "• $floorMaterial reduces flooring cost by ₹${materialAdj['floor']!.abs().toInt()}/sq.ft. It's the most economical choice.\n\n";
    } else {
      explanation +=
      "• Ceramic tile flooring is standard and practical for Kerala's climate.\n\n";
    }

    // Bathroom impact
    if (attachedBedrooms > 0) {
      explanation +=
      "• $attachedBedrooms attached bathroom(s) add ₹${(attachedBedrooms * 50000).toStringAsFixed(0)} total. Each attached bathroom needs extra plumbing, tiles, waterproofing, and fixtures.\n\n";
    }

    // Design style impact
    if (designStyle == "Contemporary") {
      explanation +=
      "• Contemporary design adds ~8% for modern finishes, larger windows, and clean lines.\n\n";
    } else if (designStyle == "Colonial") {
      explanation +=
      "• Colonial style adds ~12% for detailed woodwork, columns, and architectural elements.\n\n";
    } else {
      explanation +=
      "• Kerala Style design adds ~5% for traditional sloped roofs, verandas, and regional touches.\n\n";
    }

    // Floor impact
    if (floors > 1) {
      explanation +=
      "• Building $floors floors increases structural costs by ${(((_getFloorMultiplier() - 1.0) * 100).toInt())}%. Multi-story construction needs stronger foundations, columns, beams, and staircase work.";
    } else {
      explanation +=
      "• Single-floor construction is most economical - simpler foundation and no staircase needed.";
    }

    return explanation;
  }

  /// Generate cost reduction tips
  String generateCostReductionTips() {
    String tips = "";
    Map<String, double> materialAdj = _getMaterialCostAdjustments();
    double potentialSavings = 0;

    // Check for expensive floor material
    if (floorMaterial == "Marble") {
      double savings = area * 150.0;
      tips +=
      "• Switch from Marble to Mosaic tiles - save ~₹150/sq.ft (total ₹${_formatNumber(savings)}). Mosaic looks good and is much easier to maintain in Kerala's humid climate.\n\n";
      potentialSavings += savings;
    } else if (floorMaterial == "Mosaic Tiles") {
      double savings = area * 50.0;
      tips +=
      "• Use Ceramic tiles instead of Mosaic - save ₹50/sq.ft (total ₹${_formatNumber(savings)}). Good quality ceramic tiles perform well.\n\n";
      potentialSavings += savings;
    }

    // Check for expensive roof
    if (roofMaterial == "Clay Tiles") {
      double savings = area * 150.0;
      tips +=
      "• Consider Concrete roofing instead of Clay Tiles - save ₹150/sq.ft (total ₹${_formatNumber(savings)}). You lose traditional look but gain a modern flat roof for future expansion.\n\n";
      potentialSavings += savings;
    }

    // Check for expensive walls
    if (wallMaterial == "Laterite stone") {
      double savings = area * 50.0;
      tips +=
      "• Burnt clay bricks cost ₹50/sq.ft less than Laterite stone (save ₹${_formatNumber(savings)}). Bricks are reliable and widely available.\n\n";
      potentialSavings += savings;
    } else if (wallMaterial == "Laterite blocks") {
      double savings = area * 30.0;
      tips +=
      "• Standard bricks are ₹30/sq.ft cheaper than Laterite blocks (save ₹${_formatNumber(savings)}), though blocks are faster to build with.\n\n";
      potentialSavings += savings;
    }

    // Design simplification
    if (designStyle == "Colonial" || designStyle == "Contemporary") {
      tips +=
      "• Simplify to Kerala Style design - reduce architectural complexity and save 3-7% (₹${_formatNumber(calculateDetailedCost()['totalCost']! * 0.05)} approximately).\n\n";
    }

    // General tips if already cost-effective
    if (tips.isEmpty) {
      tips +=
      "• Your material choices are already cost-effective for quality construction. To reduce further:\n";
      tips += "  - Buy materials in bulk during off-season (June-August monsoon)\n";
      tips += "  - Negotiate labor contracts upfront\n";
      tips +=
      "  - Source local materials to avoid transportation costs\n\n";
    }

    tips +=
    "• Consider phased construction: Complete structure and basic finishes first, add premium touches later when budget allows.\n\n";
    tips +=
    "• Monitor material waste: Proper site management can save 5-8% of material costs.";

    return tips;
  }



  String _formatNumber(double number) {
    int amount = number.toInt();
    String numStr = amount.toString();
    String lastThree = numStr.substring(numStr.length - 3);
    String otherNumbers = numStr.substring(0, numStr.length - 3);
    if (otherNumbers.isNotEmpty) {
      lastThree = ',$lastThree';
    }
    String result = otherNumbers.replaceAllMapped(
      RegExp(r'(\d)(?=(\d\d)+$)'),
          (Match m) => '${m[1]},',
    );
    return result + lastThree;
  }
}