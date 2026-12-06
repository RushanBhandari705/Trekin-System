import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/trek_plan_model.dart';
import '../models/trek_route_model.dart';
import '../providers/trek_provider.dart';
import '../theme/app_theme.dart';

/// Modal bottom sheet allowing a Trekker to register a new trek plan
/// and immediately obtain an offline-verifiable signed QR Trek Pass.
Future<TrekPlan?> showCreateTrekPlanSheet(
  BuildContext context, {
  required List<TrekRoute> routes,
  required TrekProvider trekProvider,
  required String? token,
  required int? userId,
}) async {
  if (routes.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Routes not loaded yet. Connect briefly to download routes.'),
      ),
    );
    return null;
  }

  return showModalBottomSheet<TrekPlan>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) {
      return _CreateTrekPlanSheetContent(
        routes: routes,
        trekProvider: trekProvider,
        token: token,
        userId: userId,
      );
    },
  );
}

class _CreateTrekPlanSheetContent extends StatefulWidget {
  final List<TrekRoute> routes;
  final TrekProvider trekProvider;
  final String? token;
  final int? userId;

  const _CreateTrekPlanSheetContent({
    required this.routes,
    required this.trekProvider,
    required this.token,
    required this.userId,
  });

  @override
  State<_CreateTrekPlanSheetContent> createState() => _CreateTrekPlanSheetContentState();
}

class _CreateTrekPlanSheetContentState extends State<_CreateTrekPlanSheetContent> {
  final _formKey = GlobalKey<FormState>();
  final _contactNameCtrl = TextEditingController();
  final _contactPhoneCtrl = TextEditingController();

  late TrekRoute _selectedRoute;
  late DateTime _startDate;
  late DateTime _endDate;
  bool _submitting = false;
  String? _serverError;

  @override
  void initState() {
    super.initState();
    _selectedRoute = widget.routes.first;
    _startDate = DateTime.now();
    _endDate = _startDate.add(Duration(days: _selectedRoute.estimatedDays));
  }

  @override
  void dispose() {
    _contactNameCtrl.dispose();
    _contactPhoneCtrl.dispose();
    super.dispose();
  }

  String _fmtDate(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  Future<void> _pickDate({required bool isStart}) async {
    final initial = isStart ? _startDate : _endDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 2)),
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _startDate = picked;
        if (_endDate.isBefore(_startDate)) {
          _endDate = _startDate.add(Duration(days: _selectedRoute.estimatedDays));
        }
      } else {
        _endDate = picked;
      }
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _serverError = null;
    });

    final created = await widget.trekProvider.createTrekPlan(
      token: widget.token,
      userId: widget.userId,
      routeId: _selectedRoute.routeId,
      startDate: _fmtDate(_startDate),
      expectedEndDate: _fmtDate(_endDate),
      emergencyContactName: _contactNameCtrl.text.trim(),
      emergencyContactPhone: _contactPhoneCtrl.text.trim(),
    );

    if (!mounted) return;
    if (created != null) {
      Navigator.of(context).pop(created);
    } else {
      setState(() {
        _submitting = false;
        _serverError = widget.trekProvider.errorMessage ?? 'Could not create trek plan.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      padding: EdgeInsets.fromLTRB(20, 14, 20, 24 + bottomInset),
      decoration: const BoxDecoration(
        color: AppTheme.warmCream,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppTheme.mutedGreyGreen.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Create Trek Plan',
                style: GoogleFonts.nunito(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.darkCharcoal,
                ),
              ),
              Text(
                'Generates a signed QR Trek Pass you can use offline at every checkpoint.',
                style: GoogleFonts.nunito(
                  fontSize: 13,
                  color: AppTheme.mutedGreyGreen,
                ),
              ),
              const SizedBox(height: 16),

              if (_serverError != null) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.errorRed.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    _serverError!,
                    style: GoogleFonts.nunito(
                      color: AppTheme.errorRed,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],

              DropdownButtonFormField<int>(
                initialValue: _selectedRoute.routeId,
                decoration: const InputDecoration(
                  labelText: 'Trekking Corridor',
                  prefixIcon: Icon(Icons.alt_route),
                ),
                items: widget.routes
                    .map(
                      (r) => DropdownMenuItem<int>(
                        value: r.routeId,
                        child: Text('${r.routeName} (${r.estimatedDays}d)'),
                      ),
                    )
                    .toList(),
                onChanged: (val) {
                  if (val == null) return;
                  final found = widget.routes.firstWhere((r) => r.routeId == val);
                  setState(() {
                    _selectedRoute = found;
                    _endDate = _startDate.add(Duration(days: found.estimatedDays));
                  });
                },
              ),
              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () => _pickDate(isStart: true),
                      borderRadius: BorderRadius.circular(18),
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Start Date',
                          prefixIcon: Icon(Icons.calendar_today_outlined, size: 18),
                        ),
                        child: Text(_fmtDate(_startDate)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: InkWell(
                      onTap: () => _pickDate(isStart: false),
                      borderRadius: BorderRadius.circular(18),
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Expected End',
                          prefixIcon: Icon(Icons.event_available_outlined, size: 18),
                        ),
                        child: Text(_fmtDate(_endDate)),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _contactNameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Emergency Contact Name',
                  prefixIcon: Icon(Icons.contact_emergency_outlined),
                ),
                validator: (v) {
                  final trimmed = (v ?? '').trim();
                  if (trimmed.length < 2) return 'Enter emergency contact name';
                  return null;
                },
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _contactPhoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Emergency Contact Phone (10 digits)',
                  prefixIcon: Icon(Icons.phone_outlined),
                ),
                validator: (v) {
                  final trimmed = (v ?? '').trim();
                  if (!RegExp(r'^\d{10}$').hasMatch(trimmed)) {
                    return 'Phone must be exactly 10 digits';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 18),

              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _submitting ? null : _submit,
                  icon: _submitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.qr_code_2_rounded),
                  label: Text(_submitting ? 'Generating Trek Pass...' : 'Create Plan & Get QR'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
