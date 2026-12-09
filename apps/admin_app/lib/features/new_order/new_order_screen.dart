import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router.dart';
import '../../data/api_client.dart';
import '../../design/theme.dart';
import '../../l10n/l10n.dart';
import '../orders/orders_providers.dart';
import '../today/today_providers.dart';
import 'new_order_dialogs.dart';
import 'new_order_models.dart';
import 'new_order_repository.dart';
import 'new_order_steps.dart';

/// Phone-order stepper (`/new` and `/new-order`):
/// `Customer → Address → Items → Slots → Review`.
class NewOrderScreen extends ConsumerStatefulWidget {
  const NewOrderScreen({super.key});

  @override
  ConsumerState<NewOrderScreen> createState() => _NewOrderScreenState();
}

class _NewOrderScreenState extends ConsumerState<NewOrderScreen> {
  NewOrderStep _step = NewOrderStep.customer;

  // Step 1: Customer
  final TextEditingController _customerSearchController =
      TextEditingController();
  Timer? _customerSearchDebounce;
  int _searchSeq = 0;
  bool _searchingCustomers = false;
  ApiFailure? _customerSearchFailure;
  List<CustomerListItemDto> _customerResults = const <CustomerListItemDto>[];
  SelectedOrderCustomer? _selectedCustomer;

  // Step 2: Address & area check
  String? _addressesLoadedForCustomerId;
  bool _loadingAddresses = false;
  ApiFailure? _addressesFailure;
  List<AddressDto> _addresses = const <AddressDto>[];
  AddressDto? _selectedAddress;
  int _areaCheckSeq = 0;
  bool _checkingArea = false;
  CheckAddressResultDto? _areaCheckResult;
  final TextEditingController _outsideReasonController =
      TextEditingController();

  // Step 3: Catalogue, promo, Express & quote
  bool _catalogLoaded = false;
  bool _loadingCatalog = false;
  ApiFailure? _catalogFailure;
  List<CatalogCategoryDto> _categories = const <CatalogCategoryDto>[];
  PublicConfigDto? _publicConfig;
  final Map<String, int> _quantities = <String, int>{};
  bool _express = false;
  final TextEditingController _promoController = TextEditingController();
  Timer? _promoDebounce;
  int _quoteSeq = 0;
  bool _quoting = false;
  QuoteDto? _quote;
  ApiFailure? _quoteFailure;

  // Step 4: Pickup & delivery slots
  bool _loadingPickupSlots = false;
  ApiFailure? _pickupSlotsFailure;
  List<ScheduleSlotOption> _pickupSlots = const <ScheduleSlotOption>[];
  ScheduleSlotOption? _selectedPickupSlot;
  bool _allowFullPickup = false;
  final TextEditingController _capacityReasonController =
      TextEditingController();
  int _deliverySlotsSeq = 0;
  bool _loadingDeliverySlots = false;
  ApiFailure? _deliverySlotsFailure;
  List<ScheduleSlotOption> _deliverySlots = const <ScheduleSlotOption>[];
  ScheduleSlotOption? _selectedDeliverySlot;

  // Step 5: Review, payment, notes & dues override
  PaymentMethod _paymentMethod = PaymentMethod.cod;
  final TextEditingController _instructionsController = TextEditingController();
  final TextEditingController _careNoteController = TextEditingController();
  String? _duesWarningMessage;
  bool _ignoreDues = false;
  final TextEditingController _duesReasonController = TextEditingController();
  String _idempotencyKey = generateOrderIdempotencyKey();
  bool _submitting = false;
  String? _submitError;

  @override
  void dispose() {
    _customerSearchDebounce?.cancel();
    _promoDebounce?.cancel();
    _customerSearchController.dispose();
    _outsideReasonController.dispose();
    _promoController.dispose();
    _capacityReasonController.dispose();
    _instructionsController.dispose();
    _careNoteController.dispose();
    _duesReasonController.dispose();
    super.dispose();
  }

  void _rotateIdempotencyKey() {
    _idempotencyKey = generateOrderIdempotencyKey();
  }

  void _resetDraft() {
    _customerSearchDebounce?.cancel();
    _promoDebounce?.cancel();
    _searchSeq++;
    _areaCheckSeq++;
    _quoteSeq++;
    _deliverySlotsSeq++;

    _customerSearchController.clear();
    _outsideReasonController.clear();
    _promoController.clear();
    _capacityReasonController.clear();
    _instructionsController.clear();
    _careNoteController.clear();
    _duesReasonController.clear();

    setState(() {
      _step = NewOrderStep.customer;
      _searchingCustomers = false;
      _customerSearchFailure = null;
      _customerResults = const <CustomerListItemDto>[];
      _selectedCustomer = null;

      _addressesLoadedForCustomerId = null;
      _loadingAddresses = false;
      _addressesFailure = null;
      _addresses = const <AddressDto>[];
      _selectedAddress = null;
      _checkingArea = false;
      _areaCheckResult = null;

      _quantities.clear();
      _express = false;
      _quoting = false;
      _quote = null;
      _quoteFailure = null;

      _loadingPickupSlots = false;
      _pickupSlotsFailure = null;
      _pickupSlots = const <ScheduleSlotOption>[];
      _selectedPickupSlot = null;
      _allowFullPickup = false;
      _loadingDeliverySlots = false;
      _deliverySlotsFailure = null;
      _deliverySlots = const <ScheduleSlotOption>[];
      _selectedDeliverySlot = null;

      _paymentMethod = PaymentMethod.cod;
      _duesWarningMessage = null;
      _ignoreDues = false;
      _idempotencyKey = generateOrderIdempotencyKey();
      _submitting = false;
      _submitError = null;
    });
  }

  // --- Step 1: Customer handlers ---

  void _onCustomerSearchChanged(String raw) {
    _customerSearchDebounce?.cancel();
    final trimmed = raw.trim();
    if (trimmed.length < 2) {
      _searchSeq++;
      setState(() {
        _searchingCustomers = false;
        _customerSearchFailure = null;
        _customerResults = const <CustomerListItemDto>[];
      });
      return;
    }
    setState(() => _customerSearchFailure = null);
    _customerSearchDebounce = Timer(const Duration(milliseconds: 300), () {
      unawaited(_runCustomerSearch(trimmed));
    });
  }

  void _clearCustomerSearch() {
    _customerSearchDebounce?.cancel();
    _searchSeq++;
    _customerSearchController.clear();
    setState(() {
      _searchingCustomers = false;
      _customerSearchFailure = null;
      _customerResults = const <CustomerListItemDto>[];
    });
  }

  Future<void> _runCustomerSearch(String query) async {
    final seq = ++_searchSeq;
    setState(() {
      _searchingCustomers = true;
      _customerSearchFailure = null;
    });
    try {
      final items = await ref
          .read(newOrderRepositoryProvider)
          .searchCustomers(query);
      if (!mounted || seq != _searchSeq) return;
      setState(() {
        _searchingCustomers = false;
        _customerResults = items;
      });
    } on Object catch (error) {
      if (!mounted || seq != _searchSeq) return;
      setState(() {
        _searchingCustomers = false;
        _customerSearchFailure = ApiFailure.from(error);
      });
    }
  }

  void _selectCustomer(SelectedOrderCustomer customer) {
    final changed = _selectedCustomer?.id != customer.id;
    setState(() {
      _selectedCustomer = customer;
      if (changed) {
        _addressesLoadedForCustomerId = null;
        _addresses = const <AddressDto>[];
        _selectedAddress = null;
        _areaCheckResult = null;
        _outsideReasonController.clear();
        _quote = null;
        _quoteFailure = null;
        _duesWarningMessage = null;
        _ignoreDues = false;
        _duesReasonController.clear();
        _submitError = null;
        _rotateIdempotencyKey();
      }
    });
  }

  Future<void> _openAddCustomer() async {
    final created = await showAddCustomerDialog(
      context,
      initialPhoneSeed: _customerSearchController.text,
    );
    if (created == null || !mounted) return;
    _selectCustomer(SelectedOrderCustomer.fromUser(created));
  }

  // --- Step 2: Address & service area handlers ---

  Future<void> _loadAddresses({bool force = false}) async {
    final customer = _selectedCustomer;
    if (customer == null) return;
    if (!force &&
        _addressesLoadedForCustomerId == customer.id &&
        _addressesFailure == null) {
      return;
    }

    setState(() {
      _loadingAddresses = true;
      _addressesFailure = null;
    });

    try {
      final list = await ref
          .read(newOrderRepositoryProvider)
          .listAddresses(customer.id);
      if (!mounted || _selectedCustomer?.id != customer.id) return;

      AddressDto? picked = _selectedAddress;
      if (picked == null || !list.any((a) => a.id == picked!.id)) {
        picked = list.isEmpty
            ? null
            : list.firstWhere((a) => a.isPrimary, orElse: () => list.first);
      }

      setState(() {
        _loadingAddresses = false;
        _addressesLoadedForCustomerId = customer.id;
        _addresses = list;
        _selectedAddress = picked;
      });

      if (picked != null) {
        await _checkAddressArea(picked);
      }
    } on Object catch (error) {
      if (!mounted || _selectedCustomer?.id != customer.id) return;
      setState(() {
        _loadingAddresses = false;
        _addressesFailure = ApiFailure.from(error);
      });
    }
  }

  Future<void> _checkAddressArea(AddressDto address) async {
    final seq = ++_areaCheckSeq;
    setState(() {
      _checkingArea = true;
      _areaCheckResult = null;
    });
    try {
      final res = await ref
          .read(newOrderRepositoryProvider)
          .checkAddress(address);
      if (!mounted || seq != _areaCheckSeq) return;
      setState(() {
        _checkingArea = false;
        _areaCheckResult = res;
      });
    } on Object {
      if (!mounted || seq != _areaCheckSeq) return;
      setState(() {
        _checkingArea = false;
        _areaCheckResult = CheckAddressResultDto(
          served: address.serviceable,
          reason: address.notServiceableReason,
          distanceKm: null,
          verified:
              address.serviceable ||
              (address.latitude != null && address.longitude != null),
        );
      });
    }
  }

  void _onSelectAddress(AddressDto address) {
    if (_selectedAddress?.id == address.id) return;
    _outsideReasonController.clear();
    _rotateIdempotencyKey();
    setState(() {
      _selectedAddress = address;
      _submitError = null;
    });
    unawaited(_checkAddressArea(address));
  }

  Future<void> _openAddAddress() async {
    final customer = _selectedCustomer;
    if (customer == null) return;
    final created = await showAddAddressDialog(
      context,
      customerId: customer.id,
      makePrimary: _addresses.isEmpty,
    );
    if (created == null || !mounted) return;
    _outsideReasonController.clear();
    _rotateIdempotencyKey();
    setState(() {
      _addresses = <AddressDto>[..._addresses, created];
      _selectedAddress = created;
      _submitError = null;
    });
    await _checkAddressArea(created);
  }

  // --- Step 3: Items & Quote handlers ---

  Future<void> _ensureCatalogLoaded({bool force = false}) async {
    if (!force && _catalogLoaded && _catalogFailure == null) {
      if (_selectedItemsList().isNotEmpty && _quote == null && !_quoting) {
        unawaited(_refreshQuote());
      }
      return;
    }

    setState(() {
      _loadingCatalog = true;
      _catalogFailure = null;
    });
    try {
      final repo = ref.read(newOrderRepositoryProvider);
      final results = await Future.wait<Object>(<Future<Object>>[
        repo.fetchCatalog(),
        repo.fetchPublicConfig(),
      ]);
      if (!mounted) return;
      setState(() {
        _loadingCatalog = false;
        _catalogLoaded = true;
        _categories = results[0] as List<CatalogCategoryDto>;
        _publicConfig = results[1] as PublicConfigDto;
      });
      if (_selectedItemsList().isNotEmpty) {
        unawaited(_refreshQuote());
      }
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _loadingCatalog = false;
        _catalogFailure = ApiFailure.from(error);
      });
    }
  }

  List<OrderLineInput> _selectedItemsList() {
    final lines = <OrderLineInput>[];
    for (final cat in _categories) {
      for (final item in cat.items) {
        final qty = _quantities[item.id] ?? 0;
        if (qty > 0) {
          lines.add(OrderLineInput(catalogItemId: item.id, quantity: qty));
        }
      }
    }
    if (lines.isEmpty) {
      for (final entry in _quantities.entries) {
        if (entry.value > 0) {
          lines.add(
            OrderLineInput(catalogItemId: entry.key, quantity: entry.value),
          );
        }
      }
    }
    return lines;
  }

  List<String> _selectedCategoryIds() {
    final ids = <String>{};
    for (final cat in _categories) {
      for (final item in cat.items) {
        if ((_quantities[item.id] ?? 0) > 0) {
          ids.add(cat.id);
        }
      }
    }
    return ids.toList();
  }

  bool _basketAllowsExpress() {
    for (final cat in _categories) {
      final hasItemInCat = cat.items.any((it) => (_quantities[it.id] ?? 0) > 0);
      if (hasItemInCat && !cat.expressAllowed) {
        return false;
      }
    }
    return true;
  }

  void _invalidateSlotsOnBasketChange() {
    _deliverySlotsSeq++;
    _selectedPickupSlot = null;
    _selectedDeliverySlot = null;
    _deliverySlots = const <ScheduleSlotOption>[];
    _deliverySlotsFailure = null;
  }

  void _onChangeItemQuantity(String itemId, int nextQty) {
    _promoDebounce?.cancel();
    _rotateIdempotencyKey();
    setState(() {
      if (nextQty <= 0) {
        _quantities.remove(itemId);
      } else {
        _quantities[itemId] = nextQty;
      }
      if (_express && !_basketAllowsExpress()) {
        _express = false;
      }
      _invalidateSlotsOnBasketChange();
      _submitError = null;
    });
    unawaited(_refreshQuote());
  }

  void _onToggleExpress(bool next) {
    _promoDebounce?.cancel();
    _rotateIdempotencyKey();
    setState(() {
      _express = next;
      _invalidateSlotsOnBasketChange();
      _submitError = null;
    });
    unawaited(_refreshQuote());
  }

  void _onPromoChanged(String _) {
    _promoDebounce?.cancel();
    _rotateIdempotencyKey();
    if (_selectedItemsList().isEmpty) return;
    setState(() {
      _quoting = true;
      _submitError = null;
    });
    _promoDebounce = Timer(const Duration(milliseconds: 300), () {
      unawaited(_refreshQuote());
    });
  }

  Future<void> _refreshQuote() async {
    final customer = _selectedCustomer;
    final items = _selectedItemsList();
    if (customer == null || items.isEmpty) {
      _quoteSeq++;
      setState(() {
        _quoting = false;
        _quote = null;
        _quoteFailure = null;
      });
      return;
    }

    final seq = ++_quoteSeq;
    setState(() {
      _quoting = true;
      _quoteFailure = null;
    });

    try {
      final res = await ref
          .read(newOrderRepositoryProvider)
          .quoteOrder(
            customerId: customer.id,
            items: items,
            express: _express,
            promoCode: _promoController.text,
          );
      if (!mounted || seq != _quoteSeq) return;
      setState(() {
        _quoting = false;
        _quote = res;
      });
    } on Object catch (error) {
      if (!mounted || seq != _quoteSeq) return;
      setState(() {
        _quoting = false;
        _quote = null;
        _quoteFailure = ApiFailure.from(error);
      });
    }
  }

  // --- Step 4: Slots handlers ---

  Future<void> _loadPickupSlots() async {
    setState(() {
      _loadingPickupSlots = true;
      _pickupSlotsFailure = null;
    });
    try {
      final slots = await ref
          .read(newOrderRepositoryProvider)
          .fetchPickupSlots();
      if (!mounted) return;
      ScheduleSlotOption? retained = _selectedPickupSlot;
      if (retained != null) {
        final match = slots.where((s) => s == retained).toList();
        if (match.isEmpty ||
            (!match.first.available &&
                !(match.first.isFull && _allowFullPickup))) {
          retained = null;
        } else {
          retained = match.first;
        }
      }
      setState(() {
        _loadingPickupSlots = false;
        _pickupSlots = slots;
        _selectedPickupSlot = retained;
        if (retained == null) {
          _selectedDeliverySlot = null;
          _deliverySlots = const <ScheduleSlotOption>[];
        }
      });
      if (retained != null && _deliverySlots.isEmpty) {
        unawaited(_loadDeliverySlots(retained));
      }
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _loadingPickupSlots = false;
        _pickupSlotsFailure = ApiFailure.from(error);
      });
    }
  }

  void _onSelectPickupSlot(ScheduleSlotOption slot) {
    if (_selectedPickupSlot == slot && _deliverySlots.isNotEmpty) return;
    _rotateIdempotencyKey();
    setState(() {
      _selectedPickupSlot = slot;
      _selectedDeliverySlot = null;
      _deliverySlots = const <ScheduleSlotOption>[];
      _deliverySlotsFailure = null;
      if (!slot.isFull) {
        _capacityReasonController.clear();
      }
      _submitError = null;
    });
    unawaited(_loadDeliverySlots(slot));
  }

  void _onToggleAllowFullPickup(bool next) {
    _rotateIdempotencyKey();
    setState(() {
      _allowFullPickup = next;
      if (!next && (_selectedPickupSlot?.isFull ?? false)) {
        _deliverySlotsSeq++;
        _selectedPickupSlot = null;
        _selectedDeliverySlot = null;
        _deliverySlots = const <ScheduleSlotOption>[];
        _capacityReasonController.clear();
      }
    });
  }

  Future<void> _loadDeliverySlots(ScheduleSlotOption pickup) async {
    final seq = ++_deliverySlotsSeq;
    setState(() {
      _loadingDeliverySlots = true;
      _deliverySlotsFailure = null;
    });
    try {
      final slots = await ref
          .read(newOrderRepositoryProvider)
          .fetchDeliverySlots(
            pickupDate: pickup.date,
            pickupSlot: pickup.slot,
            categoryIds: _selectedCategoryIds(),
            express: _express,
          );
      if (!mounted || seq != _deliverySlotsSeq) return;
      setState(() {
        _loadingDeliverySlots = false;
        _deliverySlots = slots;
        if (_selectedDeliverySlot != null &&
            !slots.any((s) => s.available && s == _selectedDeliverySlot)) {
          _selectedDeliverySlot = null;
        }
      });
    } on Object catch (error) {
      if (!mounted || seq != _deliverySlotsSeq) return;
      setState(() {
        _loadingDeliverySlots = false;
        _deliverySlotsFailure = ApiFailure.from(error);
      });
    }
  }

  // --- Step validation & navigation ---

  bool _isCurrentStepValid() {
    switch (_step) {
      case NewOrderStep.customer:
        return _selectedCustomer != null && _selectedCustomer!.isActive;

      case NewOrderStep.address:
        if (_selectedAddress == null) return false;
        final area = evaluateAreaCheck(
          _areaCheckResult,
          checking: _checkingArea,
        );
        if (area == AreaCheckState.inside) return true;
        if (area == AreaCheckState.outside) {
          return isValidFiveCharOverrideReason(_outsideReasonController.text);
        }
        return false;

      case NewOrderStep.items:
        return _selectedItemsList().isNotEmpty &&
            !_quoting &&
            _quoteFailure == null &&
            (_quote?.canPlaceOrder ?? false);

      case NewOrderStep.slots:
        final pickup = _selectedPickupSlot;
        final delivery = _selectedDeliverySlot;
        if (pickup == null || delivery == null || !delivery.available) {
          return false;
        }
        if (pickup.isFull) {
          return _allowFullPickup &&
              isValidFiveCharOverrideReason(_capacityReasonController.text);
        }
        return pickup.available;

      case NewOrderStep.review:
        if (_duesWarningMessage != null) {
          return _ignoreDues &&
              isValidDuesOverrideReason(_duesReasonController.text);
        }
        return true;
    }
  }

  void _goNext() {
    if (!_isCurrentStepValid()) return;
    final nextIndex = _step.index + 1;
    if (nextIndex >= NewOrderStep.values.length) return;
    final nextStep = NewOrderStep.values[nextIndex];
    setState(() {
      _step = nextStep;
      _submitError = null;
    });
    switch (nextStep) {
      case NewOrderStep.customer:
        break;
      case NewOrderStep.address:
        unawaited(_loadAddresses());
      case NewOrderStep.items:
        unawaited(_ensureCatalogLoaded());
      case NewOrderStep.slots:
        unawaited(_loadPickupSlots());
      case NewOrderStep.review:
        break;
    }
  }

  void _goBack() {
    if (_step.index == 0 || _submitting) return;
    setState(() {
      _step = NewOrderStep.values[_step.index - 1];
      _submitError = null;
    });
  }

  Future<void> _placeOrder() async {
    if (_submitting || !_isCurrentStepValid()) return;
    final customer = _selectedCustomer;
    final address = _selectedAddress;
    final pickup = _selectedPickupSlot;
    final delivery = _selectedDeliverySlot;
    final quote = _quote;
    if (customer == null ||
        address == null ||
        pickup == null ||
        delivery == null ||
        quote == null) {
      return;
    }

    setState(() {
      _submitting = true;
      _submitError = null;
    });

    final trimmedPromo = _promoController.text.trim().toUpperCase();
    final effectivePromo = (quote.promoError == null && trimmedPromo.isNotEmpty)
        ? trimmedPromo
        : null;
    final trimmedInstructions = _instructionsController.text.trim();
    final trimmedCareNote = _careNoteController.text.trim();
    final areaState = evaluateAreaCheck(
      _areaCheckResult,
      checking: _checkingArea,
    );

    final dto = AdminPlaceOrderDto(
      items: _selectedItemsList(),
      express: _express,
      promoCode: effectivePromo,
      pickupDate: pickup.date,
      pickupSlot: pickup.slot,
      deliveryDate: delivery.date,
      deliverySlot: delivery.slot,
      pickupAddressId: address.id,
      deliveryAddressId: address.id,
      paymentMethod: _paymentMethod,
      instructions: trimmedInstructions.isEmpty ? null : trimmedInstructions,
      careNote: trimmedCareNote.isEmpty ? null : trimmedCareNote,
      customerId: customer.id,
      ignoreDues: _ignoreDues ? true : null,
      ignoreDuesReason: _ignoreDues ? _duesReasonController.text.trim() : null,
      outsideAreaReason: areaState == AreaCheckState.outside
          ? _outsideReasonController.text.trim()
          : null,
      capacityOverrideReason: pickup.isFull
          ? _capacityReasonController.text.trim()
          : null,
    );

    try {
      final created = await ref
          .read(newOrderRepositoryProvider)
          .placeOrder(body: dto, idempotencyKey: _idempotencyKey);
      if (!mounted) return;

      ref
        ..invalidate(todayBoardProvider)
        ..invalidate(ordersListProvider);

      final snackText = context.l10n.newOrderPlacedSnack(created.orderNumber);
      final messenger = ScaffoldMessenger.maybeOf(context);
      final router = GoRouter.maybeOf(context);

      _resetDraft();
      messenger
        ?..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(snackText)));
      if (router != null) {
        unawaited(router.push(AdminRoutes.orderDetail(created.id)));
      }
    } on Object catch (error) {
      if (!mounted) return;
      final failure = ApiFailure.from(error);
      final status = failure.statusCode;
      if (status != null && status >= 400 && status < 500) {
        // Rotate key on 4xx so the next corrected payload does not collide on Idempotency-Key.
        _rotateIdempotencyKey();
      }
      if (status == 409 && failure.code == 'DUES_OUTSTANDING') {
        setState(() {
          _submitting = false;
          _duesWarningMessage = failure.userMessage(context.l10n);
          _ignoreDues = false;
          _submitError = null;
        });
        return;
      }
      setState(() {
        _submitting = false;
        _submitError = failure.userMessage(context.l10n);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final hasProgress =
        _selectedCustomer != null || _step != NewOrderStep.customer;

    final Widget stepContent = switch (_step) {
      NewOrderStep.customer => NewOrderCustomerStep(
        searchController: _customerSearchController,
        searching: _searchingCustomers,
        searchFailure: _customerSearchFailure,
        results: _customerResults,
        selectedCustomer: _selectedCustomer,
        onSearchChanged: _onCustomerSearchChanged,
        onClearSearch: _clearCustomerSearch,
        onRetrySearch: () =>
            unawaited(_runCustomerSearch(_customerSearchController.text.trim())),
        onSelectCustomer: _selectCustomer,
        onClearSelectedCustomer: () => setState(() => _selectedCustomer = null),
        onAddCustomer: () => unawaited(_openAddCustomer()),
      ),
      NewOrderStep.address => NewOrderAddressStep(
        loading: _loadingAddresses,
        loadFailure: _addressesFailure,
        addresses: _addresses,
        selectedAddressId: _selectedAddress?.id,
        areaCheckResult: _areaCheckResult,
        checkingArea: _checkingArea,
        outsideReasonController: _outsideReasonController,
        onRetryLoad: () => unawaited(_loadAddresses(force: true)),
        onSelectAddress: _onSelectAddress,
        onAddAddress: () => unawaited(_openAddAddress()),
        onOutsideReasonChanged: () {
          _rotateIdempotencyKey();
          setState(() {});
        },
      ),
      NewOrderStep.items => NewOrderItemsStep(
        loadingCatalog: _loadingCatalog,
        catalogFailure: _catalogFailure,
        categories: _categories,
        quantities: _quantities,
        expressEnabledInConfig: _publicConfig?.expressEnabled ?? false,
        basketAllowsExpress: _basketAllowsExpress(),
        express: _express,
        promoController: _promoController,
        quoting: _quoting,
        quote: _quote,
        quoteFailure: _quoteFailure,
        onRetryCatalog: () => unawaited(_ensureCatalogLoaded(force: true)),
        onChangeQuantity: _onChangeItemQuantity,
        onToggleExpress: _onToggleExpress,
        onPromoChanged: _onPromoChanged,
      ),
      NewOrderStep.slots => NewOrderSlotsStep(
        loadingPickup: _loadingPickupSlots,
        pickupFailure: _pickupSlotsFailure,
        pickupSlots: _pickupSlots,
        selectedPickup: _selectedPickupSlot,
        allowFullPickup: _allowFullPickup,
        capacityReasonController: _capacityReasonController,
        loadingDelivery: _loadingDeliverySlots,
        deliveryFailure: _deliverySlotsFailure,
        deliverySlots: _deliverySlots,
        selectedDelivery: _selectedDeliverySlot,
        onRetryPickup: () => unawaited(_loadPickupSlots()),
        onSelectPickup: _onSelectPickupSlot,
        onToggleAllowFullPickup: _onToggleAllowFullPickup,
        onCapacityReasonChanged: () {
          _rotateIdempotencyKey();
          setState(() {});
        },
        onRetryDelivery: () {
          if (_selectedPickupSlot != null) {
            unawaited(_loadDeliverySlots(_selectedPickupSlot!));
          }
        },
        onSelectDelivery: (slot) {
          _rotateIdempotencyKey();
          setState(() {
            _selectedDeliverySlot = slot;
            _submitError = null;
          });
        },
      ),
      NewOrderStep.review => NewOrderReviewStep(
        customer: _selectedCustomer!,
        address: _selectedAddress!,
        pickupSlot: _selectedPickupSlot!,
        deliverySlot: _selectedDeliverySlot!,
        express: _express,
        quote: _quote!,
        paymentMethod: _paymentMethod,
        instructionsController: _instructionsController,
        careNoteController: _careNoteController,
        duesWarningMessage: _duesWarningMessage,
        ignoreDues: _ignoreDues,
        duesReasonController: _duesReasonController,
        submitting: _submitting,
        onSelectPaymentMethod: (next) {
          _rotateIdempotencyKey();
          setState(() => _paymentMethod = next);
        },
        onToggleIgnoreDues: (next) {
          _rotateIdempotencyKey();
          setState(() => _ignoreDues = next);
        },
        onDuesReasonChanged: () => setState(() {}),
      ),
    };

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.tabNewOrder),
        actions: [
          if (hasProgress)
            IconButton(
              tooltip: l10n.newOrderResetTooltip,
              onPressed: _submitting ? null : _resetDraft,
              icon: const Icon(Icons.restart_alt, size: IdSize.iconLg),
            ),
        ],
      ),
      body: Column(
        children: [
          _NewOrderStepperHeader(currentStep: _step),
          Divider(height: 1, color: c.border),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                IdSpace.s4,
                IdSpace.s4,
                IdSpace.s4,
                IdSpace.s6,
              ),
              child: stepContent,
            ),
          ),
          _NewOrderBottomBar(
            step: _step,
            canProceed: _isCurrentStepValid(),
            submitting: _submitting,
            errorMessage: _submitError,
            onBack: _goBack,
            onNext: _goNext,
            onPlaceOrder: () => unawaited(_placeOrder()),
          ),
        ],
      ),
    );
  }
}

class _NewOrderStepperHeader extends StatelessWidget {
  const _NewOrderStepperHeader({required this.currentStep});

  final NewOrderStep currentStep;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final t = context.text;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(
        horizontal: IdSpace.s4,
        vertical: IdSpace.s2,
      ),
      child: Row(
        children: [
          for (var i = 0; i < NewOrderStep.values.length; i++) ...[
            if (i > 0)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: IdSpace.s1),
                child: Icon(
                  Icons.chevron_right,
                  size: IdSize.iconSm,
                  color: c.textMuted,
                ),
              ),
            _StepPill(
              number: i + 1,
              label: NewOrderStep.values[i].label(l10n),
              isActive: i == currentStep.index,
              isDone: i < currentStep.index,
              colors: c,
              text: t,
            ),
          ],
        ],
      ),
    );
  }
}

class _StepPill extends StatelessWidget {
  const _StepPill({
    required this.number,
    required this.label,
    required this.isActive,
    required this.isDone,
    required this.colors,
    required this.text,
  });

  final int number;
  final String label;
  final bool isActive;
  final bool isDone;
  final IdColors colors;
  final IdTextStyles text;

  @override
  Widget build(BuildContext context) {
    final bg = isActive
        ? colors.primarySoft
        : (isDone ? colors.successSoft : colors.surfaceSoft);
    final fg = isActive
        ? colors.primary
        : (isDone ? colors.success : colors.textMuted);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: IdSpace.s3,
        vertical: IdSpace.s1,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(IdRadius.full),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isDone)
            Icon(Icons.check, size: IdSize.iconSm, color: fg)
          else
            Text(
              '$number.',
              style: text.labelSm.copyWith(
                color: fg,
                fontWeight: FontWeight.w700,
              ),
            ),
          const SizedBox(width: 4),
          Text(
            label,
            style: text.labelSm.copyWith(
              color: fg,
              fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _NewOrderBottomBar extends StatelessWidget {
  const _NewOrderBottomBar({
    required this.step,
    required this.canProceed,
    required this.submitting,
    required this.errorMessage,
    required this.onBack,
    required this.onNext,
    required this.onPlaceOrder,
  });

  final NewOrderStep step;
  final bool canProceed;
  final bool submitting;
  final String? errorMessage;
  final VoidCallback onBack;
  final VoidCallback onNext;
  final VoidCallback onPlaceOrder;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.colors;
    final isReview = step == NewOrderStep.review;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(top: BorderSide(color: c.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            IdSpace.s4,
            IdSpace.s3,
            IdSpace.s4,
            IdSpace.s3,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (errorMessage != null) ...[
                Semantics(
                  liveRegion: true,
                  child: Container(
                    key: const ValueKey<String>('new-order-error-banner'),
                    padding: const EdgeInsets.all(IdSpace.s3),
                    decoration: BoxDecoration(
                      color: c.dangerSoft,
                      borderRadius: BorderRadius.circular(IdRadius.md),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.error_outline,
                          size: IdSize.iconMd,
                          color: c.danger,
                        ),
                        const SizedBox(width: IdSpace.s2),
                        Expanded(
                          child: Text(
                            errorMessage!,
                            style: context.text.caption.copyWith(
                              color: c.danger,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: IdSpace.s2),
              ],
              Row(
                children: [
                  if (step != NewOrderStep.customer) ...[
                    OutlinedButton(
                      key: const ValueKey<String>('new-order-back-button'),
                      onPressed: submitting ? null : onBack,
                      child: Text(l10n.newOrderBackButton),
                    ),
                    const SizedBox(width: IdSpace.s3),
                  ],
                  Expanded(
                    child: isReview
                        ? FilledButton(
                            key: const ValueKey<String>(
                              'new-order-place-button',
                            ),
                            onPressed: submitting || !canProceed
                                ? null
                                : onPlaceOrder,
                            child: submitting
                                ? SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: c.onPrimary,
                                    ),
                                  )
                                : Text(l10n.newOrderPlaceButton),
                          )
                        : FilledButton(
                            key: const ValueKey<String>(
                              'new-order-next-button',
                            ),
                            onPressed: canProceed ? onNext : null,
                            child: Text(l10n.newOrderNextButton),
                          ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
