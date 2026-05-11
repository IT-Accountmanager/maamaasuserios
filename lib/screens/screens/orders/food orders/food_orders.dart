import 'package:maamaas/screens/screens/orders/food%20orders/food_helper.dart';
import '../../../../Services/Auth_service/delivery_service.dart';
import '../../../../Services/Auth_service/food_authservice.dart';
import '../../../../Services/websockets/web_socket_manager.dart';
import '../../../../Services/scaffoldmessenger/messenger.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:maamaas/widgets/widgets/phonecall.dart';
import '../../../../Models/delivery/fooddelivery.dart';
import '../../../../Models/food/orders_model.dart';
import '../../supportteam/tickets_screen.dart';
import '../../../Invoices/food _pdf.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../live_tracking.dart';
import 'dart:async';

// ── Design Tokens ─────────────────────────────────────────────────────────────
class _T {
  static const bg = Color(0xFFF6F7F9);
  static const surface = Colors.white;
  static const ink = Color(0xFF111827);
  static const muted = Color(0xFF6B7280);
  static const border = Color(0xFFE5E7EB);
  static const accent = Color(0xFFFF5722); // food-orange accent
  static const green = Color(0xFF16A34A);
  static const amber = Color(0xFFF59E0B);
  static const blue = Color(0xFF2563EB);
  static const Color _brandOrange = Color(0xFFFF6B35);

  static const h1 = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w700,
    color: ink,
    letterSpacing: -0.5,
  );
  static const h2 = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: ink,
    letterSpacing: -0.2,
  );
  static const body = TextStyle(fontSize: 13, color: muted, height: 1.4);
  static const label = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w600,
    color: muted,
    letterSpacing: 0.5,
  );
}

// ignore: camel_case_types
class food_orders extends StatefulWidget {
  const food_orders({super.key});

  @override
  State<food_orders> createState() => _food_ordersState();
}

// ignore: camel_case_types
class _food_ordersState extends State<food_orders> {
  bool isLoading = true;
  List<Order> orders = [];

  @override
  void initState() {
    super.initState();
    _loadOrders();
  }

  Future<void> _loadOrders() async {
    setState(() => isLoading = true);
    try {
      final response = await food_Authservice.getAllOrders();
      final fetchedOrders = response
          .map((json) => Order.fromJson(json))
          .toList();
      setState(() => orders = fetchedOrders);
      for (var order in orders.where((o) => o.isActive)) {
        _listenOrderStatus(order.orderId);
      }
    } catch (e) {
      AppAlert.error(context, 'Error loading orders: $e');
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  void _listenOrderStatus(int orderId) {
    WebSocketManager().subscribeOrderStatus(orderId, (data) {
      if (!mounted) return;
      final newStatus = OrderStatus.fromString(data['status']);
      setState(() {
        final index = orders.indexWhere((o) => o.orderId == orderId);
        if (index != -1) {
          orders[index] = orders[index].copyWith(status: newStatus);
        }
      });
    });
  }

  @override
  void dispose() {
    for (var order in orders) {
      WebSocketManager().unsubscribeOrderStatus(order.orderId);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _buildFoodOrderList();

  Widget _buildFoodOrderList() {
    if (isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: _T.accent, strokeWidth: 2),
      );
    }

    final activeOrders = orders
        .where((o) => o.isActive)
        .toList()
        .reversed
        .toList();
    final pastOrders = orders
        .where((o) => !o.isActive)
        .toList()
        .reversed
        .toList();

    if (orders.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.receipt_long_outlined, size: 48, color: _T.border),
            const SizedBox(height: 12),
            const Text("No orders yet", style: _T.h2),
            const SizedBox(height: 4),
            const Text("Your food orders will appear here", style: _T.body),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadOrders,
      color: _T.accent,
      child: ListView(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 20.h),
        children: [
          if (activeOrders.isNotEmpty) ...[
            _sectionLabel("Active Orders", dot: _T.accent),
            SizedBox(height: 10.h),
            ...activeOrders.map(
              (order) => OrderCard(
                order: order,
                isActive: true,
                onTap: () => _navigateToOrderDetails(context, order),
              ),
            ),
            SizedBox(height: 24.h),
          ],
          if (pastOrders.isNotEmpty) ...[
            _sectionLabel("Past Orders"),
            SizedBox(height: 10.h),
            ...pastOrders.map(
              (order) => OrderCard(
                order: order,
                isActive: false,
                onTap: () => _navigateToOrderDetails(context, order),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _sectionLabel(String text, {Color dot = _T.muted}) {
    return Row(
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Text(
          text.toUpperCase(),
          style: _T.label.copyWith(color: _T.ink, fontSize: 11),
        ),
      ],
    );
  }

  void _navigateToOrderDetails(BuildContext context, Order order) {
    WebSocketManager().unsubscribeOrderStatus(order.orderId);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => OrderDetailsScreen(
          orderId: order.orderId,
          order: order,
          formattedDate: DateFormat('dd MMM yyyy').format(order.parsedDateTime),
          formattedTime: DateFormat('hh:mm a').format(order.parsedDateTime),
          items: order.items,
          isActive: order.isActive,
          date: order.date,
          time: order.time,
        ),
      ),
    ).then((_) {
      // Re-subscribe when we come back
      if (order.isActive) _listenOrderStatus(order.orderId);
    });
  }
}

// ── Order Card ────────────────────────────────────────────────────────────────
class OrderCard extends StatefulWidget {
  final Order order;
  final bool isActive;
  final VoidCallback onTap;

  const OrderCard({
    Key? key,
    required this.order,
    required this.isActive,
    required this.onTap,
  }) : super(key: key);

  @override
  State<OrderCard> createState() => _OrderCardState();
}

class _OrderCardState extends State<OrderCard> {
  int currentRating = 0;
  bool isLoadingRating = true;
  late bool isCancelled;
  final Map<int, bool> _submittedOrders = {};

  @override
  void initState() {
    super.initState();
    isCancelled = widget.order.status == OrderStatus.cancelled;
    _fetchRating();
  }

  Future<void> _fetchRating() async {
    final rating = await food_Authservice.fetchRating(widget.order.orderId);
    if (mounted)
      setState(() {
        currentRating = rating;
        isLoadingRating = false;
      });
  }

  Future<bool> _submitRating(int rating) async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getInt('userId');
    if (userId == null) return false;
    final success = await food_Authservice.submitRating(
      userId,
      widget.order.orderId,
      rating,
    );
    if (!mounted) return false;
    if (success) {
      AppAlert.success(context, "Thanks for your feedback!");
    } else {
      AppAlert.error(context, "Failed to submit feedback.");
    }
    return success;
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final statusColor = FoodOrdersHelper.getStatusColor(order.status);

    return Container(
      margin: EdgeInsets.only(bottom: 12.h),
      decoration: BoxDecoration(
        color: _T.surface,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(
          color: isCancelled ? _T.border : statusColor.withOpacity(0.25),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: widget.onTap,
          borderRadius: BorderRadius.circular(14.r),
          child: Padding(
            padding: EdgeInsets.all(16.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(order, statusColor),
                if (widget.isActive && !isCancelled) ...[
                  SizedBox(height: 14.h),
                  _buildProgressBar(order),
                ],
                if (isCancelled) ...[
                  SizedBox(height: 10.h),
                  _buildCancelledTag(),
                ],
                if (!widget.isActive &&
                    !order.isRated &&
                    order.status == OrderStatus.completed &&
                    !isCancelled) ...[
                  Divider(height: 24.h, color: _T.border),
                  _buildRatingRow(order.orderId),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(Order order, Color statusColor) {
    final dateTime = DateTime.parse(order.orderDateAndTime);
    final formattedDate = DateFormat('dd MMM yyyy, hh:mm a').format(dateTime);
    final orderTypeLabel = order.orderType
        .toString()
        .split('.')
        .last
        .replaceAll('_', ' ');

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Left: order info
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Order #${order.id}", style: _T.h2),
              SizedBox(height: 4.h),
              Text(formattedDate, style: _T.body),
            ],
          ),
        ),
        // Right: type chip + arrow
        Row(
          children: [
            Container(
              padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
              decoration: BoxDecoration(
                color: statusColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(6.r),
              ),
              child: Text(
                orderTypeLabel,
                style: TextStyle(
                  fontSize: 11.sp,
                  fontWeight: FontWeight.w600,
                  color: statusColor,
                ),
              ),
            ),
            SizedBox(width: 8.w),
            Icon(Icons.chevron_right_rounded, size: 18, color: _T.muted),
          ],
        ),
      ],
    );
  }

  Widget _buildProgressBar(Order order) {
    final steps = [
      _ProgressStep("Confirmed", OrderStatus.confirmed),
      _ProgressStep("Preparing", OrderStatus.beingPrepared),
      _ProgressStep("Ready", OrderStatus.orderIsReady),
      _ProgressStep("Delivered", OrderStatus.completed),
    ];

    final currentIndex = _stepIndex(order.status);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _statusLabel(order.status).toUpperCase(),
          style: _T.label.copyWith(color: _T.accent, fontSize: 10),
        ),
        SizedBox(height: 8.h),
        Row(
          children: List.generate(steps.length * 2 - 1, (i) {
            if (i.isOdd) {
              // connector line
              final filled = i ~/ 2 < currentIndex;
              return Expanded(
                child: Container(
                  height: 2,
                  color: filled ? _T.accent : _T.border,
                ),
              );
            }
            final stepI = i ~/ 2;
            final done = stepI < currentIndex;
            final active = stepI == currentIndex;
            return _dot(done: done, active: active);
          }),
        ),
        SizedBox(height: 6.h),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: steps
              .map(
                (s) => SizedBox(
                  width: 60.w,
                  child: Text(
                    s.label,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 9.sp,
                      color: _T.muted,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              )
              .toList(),
        ),
      ],
    );
  }

  Widget _dot({required bool done, required bool active}) {
    return Container(
      width: 18,
      height: 18,
      decoration: BoxDecoration(
        color: done
            ? _T.accent
            : active
            ? _T.accent.withOpacity(0.15)
            : _T.border,
        shape: BoxShape.circle,
        border: Border.all(
          color: active ? _T.accent : Colors.transparent,
          width: 2,
        ),
      ),
      child: done
          ? const Icon(Icons.check_rounded, size: 10, color: Colors.white)
          : null,
    );
  }

  int _stepIndex(OrderStatus status) {
    switch (status) {
      case OrderStatus.confirmed:
        return 0;
      case OrderStatus.beingPrepared:
        return 1;
      case OrderStatus.orderIsReady:
      case OrderStatus.waitingForPickup:
        return 2;
      case OrderStatus.ontheway:
      case OrderStatus.completed:
        return 3;
      default:
        return 0;
    }
  }

  String _statusLabel(OrderStatus status) {
    switch (status) {
      case OrderStatus.hold:
        return "On hold";
      case OrderStatus.pending:
        return "Not accepted";
      case OrderStatus.confirmed:
        return "Order confirmed";
      case OrderStatus.beingPrepared:
        return "Preparing your food";
      case OrderStatus.orderIsReady:
        return "Order ready";
      case OrderStatus.waitingForPickup:
        return "Waiting for pickup";
      case OrderStatus.ontheway:
        return "On the way";
      case OrderStatus.completed:
        return "Delivered";
      default:
        return "Processing";
    }
  }

  Widget _buildCancelledTag() {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(6.r),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.cancel_outlined, size: 12.sp, color: _T.muted),
          SizedBox(width: 4.w),
          Text(
            "Cancelled",
            style: TextStyle(
              fontSize: 11.sp,
              fontWeight: FontWeight.w500,
              color: _T.muted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRatingRow(int orderId) {
    final isSubmitted = _submittedOrders[orderId] ?? false;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("Rate this order", style: _T.h2.copyWith(fontSize: 13)),
        SizedBox(height: 8.h),
        Row(
          children: List.generate(5, (i) {
            final filled = i < currentRating;
            return GestureDetector(
              onTap: isSubmitted
                  ? null
                  : () async {
                      setState(() => currentRating = i + 1);
                      final success = await _submitRating(currentRating);
                      if (success) {
                        setState(() => _submittedOrders[orderId] = true);
                      }
                    },
              child: Padding(
                padding: EdgeInsets.only(right: 4.w),
                child: Icon(
                  filled ? Icons.star_rounded : Icons.star_outline_rounded,
                  size: 28,
                  color: filled ? _T.amber : _T.border,
                ),
              ),
            );
          }),
        ),
      ],
    );
  }
}

class _ProgressStep {
  final String label;
  final OrderStatus status;
  const _ProgressStep(this.label, this.status);
}

// ── Order Details Screen ───────────────────────────────────────────────────────
class OrderDetailsScreen extends StatefulWidget {
  final int orderId;
  final Order order;
  final String formattedDate;
  final String formattedTime;
  final List<OrderItem> items;
  final bool isActive;
  final String date;
  final String time;

  const OrderDetailsScreen({
    super.key,
    required this.orderId,
    required this.order,
    required this.formattedDate,
    required this.formattedTime,
    required this.items,
    required this.isActive,
    required this.date,
    required this.time,
  });

  @override
  State<OrderDetailsScreen> createState() => _OrderDetailsScreenState();
}

class _OrderDetailsScreenState extends State<OrderDetailsScreen> {
  DeliveryOrderModel? deliveryModel;
  bool isLoadingDelivery = true;
  late Order order;

  @override
  void initState() {
    super.initState();
    order = widget.order;
    _loadDeliveryOrder();
    _listenOrderStatus();
  }

  void _listenOrderStatus() {
    WebSocketManager().subscribeOrderStatus(widget.orderId, (data) {
      if (!mounted) return;
      setState(
        () => order = order.copyWith(
          status: OrderStatus.fromString(data['status']),
        ),
      );
    });
  }

  @override
  void dispose() {
    WebSocketManager().unsubscribeOrderStatus(widget.orderId);
    super.dispose();
  }

  Future<void> _loadDeliveryOrder() async {
    try {
      final result = await DeliveryOrderService.getOrder(widget.order.orderId);
      if (mounted) {
        setState(() {
          deliveryModel = result;
          isLoadingDelivery = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => isLoadingDelivery = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final statusColor = FoodOrdersHelper.getStatusColor(order.status);
    final isScheduled = widget.order.sheduled == true;

    return Scaffold(
      backgroundColor: _T.bg,
      appBar: AppBar(
        backgroundColor: _T.surface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 18,
            color: _T.ink,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          "Order Details",
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: _T.ink,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, color: _T.border),
        ),
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.all(16.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Order ID + Status ───────────────────────────────────────
            Container(
              padding: EdgeInsets.all(16.w),
              decoration: _cardDecor(),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Order #${widget.order.id}", style: _T.h1),
                        SizedBox(height: 4.h),
                        Text(
                          "${widget.formattedDate}  ·  ${widget.formattedTime}",
                          style: _T.body,
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 10.w,
                      vertical: 5.h,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                    child: Text(
                      order.status.label,
                      style: TextStyle(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w600,
                        color: statusColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            SizedBox(height: 12.h),

            // ── Info Row ────────────────────────────────────────────────
            Container(
              padding: EdgeInsets.all(16.w),
              decoration: _cardDecor(),
              child: Column(
                children: [
                  _infoRow(
                    Icons.local_dining_outlined,
                    "Order Type",
                    widget.order.orderType.name.replaceAll('_', ' '),
                  ),
                  if (isScheduled) ...[
                    Divider(height: 16.h, color: _T.border),
                    _infoRow(
                      Icons.event_outlined,
                      "Scheduled Date",
                      widget.order.date,
                    ),
                    _infoRow(
                      Icons.schedule_outlined,
                      "Scheduled Time",
                      widget.order.time,
                    ),
                  ],
                ],
              ),
            ),

            // ── Live Tracking ───────────────────────────────────────────
            if (widget.order.orderType == OrderType.DELIVERY) ...[
              SizedBox(height: 12.h),
              _sectionHeader("Live Tracking"),
              SizedBox(height: 8.h),
              ModernDeliveryTracking(
                orderId: widget.order.orderId,
                orderStatus: widget.order.status,
                deliveryModel: deliveryModel,
                onRefresh: _loadDeliveryOrder,
              ),
            ],

            SizedBox(height: 12.h),

            // ── Items ───────────────────────────────────────────────────
            _sectionHeader("Items"),
            SizedBox(height: 8.h),
            Container(
              decoration: _cardDecor(),
              child: Column(
                children: widget.items
                    .asMap()
                    .entries
                    .map(
                      (e) => Column(
                        children: [
                          _buildOrderItem(e.value),
                          if (e.key < widget.items.length - 1)
                            Divider(
                              height: 1,
                              indent: 16.w,
                              endIndent: 16.w,
                              color: _T.border,
                            ),
                        ],
                      ),
                    )
                    .toList(),
              ),
            ),

            SizedBox(height: 12.h),

            // ── Order Summary ───────────────────────────────────────────
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _sectionHeader("Summary"),
                // if (widget.order.status == OrderStatus.completed) ...[
                //   SizedBox(width: 10.w),
                //   GestureDetector(
                //     onTap: () async {
                //       print("Invoice clicked");
                //       AppAlert.info(context, "Generating invoice...");
                //       await FoodPdf().downloadInvoice(order.orderId);
                //     },
                //     child: Container(
                //       padding: EdgeInsets.symmetric(
                //         horizontal: 10.w,
                //         vertical: 5.h,
                //       ),
                //       decoration: BoxDecoration(
                //         color: _T.blue,
                //         borderRadius: BorderRadius.circular(7.r),
                //       ),
                //       child: Row(
                //         children: [
                //           Icon(
                //             Icons.receipt_outlined,
                //             size: 13.sp,
                //             color: Colors.white,
                //           ),
                //           SizedBox(width: 4.w),
                //           Text(
                //             "Invoice",
                //             style: TextStyle(
                //               fontSize: 12.sp,
                //               fontWeight: FontWeight.w600,
                //               color: Colors.white,
                //             ),
                //           ),
                //         ],
                //       ),
                //     ),
                //   ),
                // ],
              ],
            ),
            SizedBox(height: 8.h),
            _buildOrderSummary(),

            SizedBox(height: 16.h),

            _buildDownloadButton(context),
            SizedBox(height: 16.h),
            // ── Help ────────────────────────────────────────────────────
            _buildNeedHelpSection(),

            SizedBox(height: 24.h),
          ],
        ),
      ),
    );
  }

  BoxDecoration _cardDecor() => BoxDecoration(
    color: _T.surface,
    borderRadius: BorderRadius.circular(14.r),
    border: Border.all(color: _T.border),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withOpacity(0.03),
        blurRadius: 6,
        offset: const Offset(0, 2),
      ),
    ],
  );

  Widget _sectionHeader(String title) => Text(
    title.toUpperCase(),
    style: _T.label.copyWith(color: _T.ink, fontSize: 11),
  );

  Widget _infoRow(IconData icon, String label, String value) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 6.h),
      child: Row(
        children: [
          Icon(icon, size: 16, color: _T.muted),
          SizedBox(width: 10.w),
          Text(label, style: _T.body),
          const Spacer(),
          Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: _T.ink,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderItem(OrderItem item) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Qty badge
          Container(
            width: 28.w,
            height: 28.w,
            decoration: BoxDecoration(
              color: _T.bg,
              borderRadius: BorderRadius.circular(6.r),
              border: Border.all(color: _T.border),
            ),
            child: Center(
              child: Text(
                "${item.quantity}×",
                style: TextStyle(
                  fontSize: 11.sp,
                  fontWeight: FontWeight.w700,
                  color: _T.ink,
                ),
              ),
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Text(
              item.dishName,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: _T.ink,
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                "₹${item.totalPrice.toStringAsFixed(0)}",
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: _T.ink,
                ),
              ),
              Text(
                "₹${item.price.toStringAsFixed(0)} each",
                style: _T.body.copyWith(fontSize: 11),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildOrderSummary() {
    final o = widget.order;

    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: _cardDecor(),
      child: Column(
        children: [
          _summaryRow("Subtotal", o.subTotal),
          _summaryRow("SGST", o.sgst),
          _summaryRow("CGST", o.cgst),
          if (o.discountAmount > 0)
            _summaryRow("Discount", -o.discountAmount, color: _T.green),
          _summaryRow("Platform Charges", o.platformCharges),
          if (o.orderType != OrderType.DINE_IN)
            _summaryRow("Packing Charges", o.packingCharges),
          if (o.orderType == OrderType.DELIVERY)
            _summaryRow("Delivery Charges", o.deliveryCharges),
          Divider(height: 20.h, color: _T.border),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "Total",
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: _T.ink,
                ),
              ),
              Row(
                children: [
                  Text(
                    "₹${o.grandTotal.toStringAsFixed(2)}",
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: _T.ink,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _summaryRow(String title, double amount, {Color? color}) {
    final isNegative = amount < 0;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4.h),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: _T.body),
          Text(
            "${isNegative ? '-' : ''}₹${amount.abs().toStringAsFixed(2)}",
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: color ?? _T.ink,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDownloadButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52.h,
      child: ElevatedButton(
        onPressed: () async {
          AppAlert.info(context, "Generating invoice...");
          await FoodPdf().downloadInvoice(widget.orderId);
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: _T._brandOrange,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.download_rounded, size: 20),
            SizedBox(width: 8.w),
            const Text(
              "Download Invoice",
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.2,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNeedHelpSection() {
    return GestureDetector(
      onTap: () => _showHelpBottomSheet(context),
      child: Container(
        padding: EdgeInsets.all(16.w),
        decoration: BoxDecoration(
          color: _T.ink,
          borderRadius: BorderRadius.circular(14.r),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.support_agent_outlined,
                color: Colors.white,
                size: 20,
              ),
            ),
            SizedBox(width: 12.w),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Need help?",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    "We're available 24/7",
                    style: TextStyle(color: Colors.white54, fontSize: 12),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios_rounded,
              size: 14,
              color: Colors.white54,
            ),
          ],
        ),
      ),
    );
  }

  void _showHelpBottomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 32.h),
        decoration: BoxDecoration(
          color: _T.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36.w,
              height: 4.h,
              margin: EdgeInsets.only(bottom: 20.h),
              decoration: BoxDecoration(
                color: _T.border,
                borderRadius: BorderRadius.circular(4.r),
              ),
            ),
            const Text(
              "How can we help?",
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: _T.ink,
              ),
            ),
            SizedBox(height: 16.h),
            _helpTile(
              icon: Icons.phone_outlined,
              color: _T.blue,
              title: "Call Support",
              subtitle: "24/7 support team",
              onTap: () {
                Navigator.pop(context);
                phonecall.makePhoneCall('+919063888450');
              },
            ),
            // _helpTile(
            //   icon: Icons.chat_bubble_outline_rounded,
            //   color: _T.green,
            //   title: "Live Chat",
            //   subtitle: "Chat with our team",
            //   onTap: () => Navigator.pop(context),
            // ),
            _helpTile(
              icon: Icons.flag_outlined,
              color: _T.amber,
              title: "Report an Issue",
              subtitle: "Problem with your order?",
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => CreateTicketScreen(
                      orderId: widget.orderId,
                      serviceType: "FOOD_AND_BEVERAGES",
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _helpTile({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: EdgeInsets.only(bottom: 10.h),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: _T.border),
      ),
      child: ListTile(
        contentPadding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 4.h),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12.r),
        ),
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.08),
            borderRadius: BorderRadius.circular(8.r),
          ),
          child: Icon(icon, color: color, size: 18),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: _T.ink,
          ),
        ),
        subtitle: Text(subtitle, style: _T.body.copyWith(fontSize: 12)),
        trailing: const Icon(
          Icons.chevron_right_rounded,
          size: 18,
          color: _T.muted,
        ),
        onTap: onTap,
      ),
    );
  }
}
