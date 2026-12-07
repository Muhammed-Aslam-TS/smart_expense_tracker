import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/models/chat_models.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/antigravity_spring_button.dart';
import '../../../../core/widgets/glass_container.dart';
import '../providers/chat_providers.dart';

/// Opens a bottom sheet to start a Trip & Travel chat, Celebration/Function chat,
/// 1-on-1 direct chat, or general Group chat.
Future<ChatRoomModel?> showCreateChatSheet(BuildContext context) {
  return showModalBottomSheet<ChatRoomModel>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => const CreateChatSheet(),
  );
}

class CreateChatSheet extends ConsumerStatefulWidget {
  const CreateChatSheet({super.key});

  @override
  ConsumerState<CreateChatSheet> createState() => _CreateChatSheetState();
}

class _CreateChatSheetState extends ConsumerState<CreateChatSheet> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _destinationController = TextEditingController();
  final _budgetController = TextEditingController();
  final _participantController = TextEditingController();

  ChatRoomKind _kind = ChatRoomKind.tripTravel;
  final List<String> _otherParticipants = [];
  DateTime? _startDate;
  DateTime? _endDate;
  bool _linkGroupExpenses = true;

  @override
  void dispose() {
    _titleController.dispose();
    _destinationController.dispose();
    _budgetController.dispose();
    _participantController.dispose();
    super.dispose();
  }

  void _addParticipant() {
    final name = _participantController.text.trim();
    if (name.isEmpty) return;
    if (!_otherParticipants.any((p) => p.toLowerCase() == name.toLowerCase())) {
      setState(() {
        _otherParticipants.add(name);
        _participantController.clear();
      });
    }
  }

  Future<void> _pickDates() async {
    final now = DateTime.now();
    if (_kind == ChatRoomKind.tripTravel) {
      final range = await showDateRangePicker(
        context: context,
        firstDate: DateTime(now.year - 1),
        lastDate: DateTime(now.year + 3),
        initialDateRange: _startDate != null && _endDate != null
            ? DateTimeRange(start: _startDate!, end: _endDate!)
            : null,
      );
      if (range != null && mounted) {
        setState(() {
          _startDate = range.start;
          _endDate = range.end;
        });
      }
    } else {
      final picked = await showDatePicker(
        context: context,
        initialDate: _startDate ?? now,
        firstDate: DateTime(now.year - 1),
        lastDate: DateTime(now.year + 3),
      );
      if (picked != null && mounted) {
        setState(() {
          _startDate = picked;
          _endDate = picked;
        });
      }
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    if (_participantController.text.trim().isNotEmpty) {
      _addParticipant();
    }

    final budget = double.tryParse(_budgetController.text.trim());
    final room = await ref.read(chatActionsProvider).createRoom(
          title: _titleController.text,
          kind: _kind,
          participants: _otherParticipants,
          destination: _destinationController.text,
          startDate: _startDate,
          endDate: _endDate,
          budget: budget,
          createLinkedExpenseGroup:
              _kind != ChatRoomKind.direct && _linkGroupExpenses,
        );

    if (mounted) {
      Navigator.of(context).pop(room);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final isTripOrEvent = _kind == ChatRoomKind.tripTravel ||
        _kind == ChatRoomKind.celebration ||
        _kind == ChatRoomKind.functionEvent;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: GlassContainer(
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppConstants.sheetBorderRadius),
        ),
        tintColor: theme.colorScheme.surface.withValues(alpha: 0.96),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: context.appTheme.mutedText.withValues(alpha: 0.4),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                Text(
                  'New Chat / Trip',
                  style: theme.textTheme.headlineSmall,
                ),
                const SizedBox(height: 14),

                // Kind selector
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: ChatRoomKind.values.map((kind) {
                    final selected = kind == _kind;
                    return ChoiceChip(
                      avatar: Icon(
                        kind.icon,
                        size: 16,
                        color: selected ? kind.color : null,
                      ),
                      label: Text(kind.label),
                      selected: selected,
                      onSelected: (_) => setState(() => _kind = kind),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),

                // Title / Friend Name
                TextFormField(
                  controller: _titleController,
                  autofocus: true,
                  decoration: InputDecoration(
                    labelText: _kind == ChatRoomKind.direct
                        ? 'Person Name'
                        : _kind == ChatRoomKind.tripTravel
                            ? 'Trip Title'
                            : 'Event / Chat Name',
                    hintText: _kind == ChatRoomKind.direct
                        ? 'e.g., Rahul'
                        : _kind == ChatRoomKind.tripTravel
                            ? 'e.g., Goa Road Trip'
                            : 'e.g., Wedding Reception / Birthday',
                    prefixIcon: Icon(_kind.icon),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter a name';
                    }
                    return null;
                  },
                ),

                if (isTripOrEvent) ...[
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _destinationController,
                    decoration: InputDecoration(
                      labelText: _kind == ChatRoomKind.tripTravel
                          ? 'Destination (optional)'
                          : 'Venue / Location (optional)',
                      hintText: _kind == ChatRoomKind.tripTravel
                          ? 'e.g., North Goa, Manali'
                          : 'e.g., Taj Banquet Hall',
                      prefixIcon: const Icon(Icons.place_outlined),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _budgetController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                              RegExp(r'^\d*\.?\d{0,2}'),
                            ),
                          ],
                          decoration: const InputDecoration(
                            labelText: 'Budget (optional)',
                            prefixText: '${AppConstants.currencySymbol} ',
                            hintText: '0.00',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      OutlinedButton.icon(
                        onPressed: _pickDates,
                        icon: const Icon(Icons.date_range_rounded, size: 18),
                        label: Text(
                          _startDate == null
                              ? 'Dates'
                              : _endDate != null && _endDate != _startDate
                                  ? '${DateFormat('MMM d').format(_startDate!)} - ${DateFormat('MMM d').format(_endDate!)}'
                                  : DateFormat('MMM d, yyyy')
                                      .format(_startDate!),
                        ),
                      ),
                    ],
                  ),
                ],

                // Participants for multi-person rooms
                if (_kind != ChatRoomKind.direct) ...[
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _participantController,
                          onSubmitted: (_) => _addParticipant(),
                          decoration: const InputDecoration(
                            labelText: 'Add Member / Friend',
                            hintText: 'Enter name',
                            prefixIcon: Icon(Icons.person_add_alt_1_rounded),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        height: 50,
                        child: ElevatedButton(
                          onPressed: _addParticipant,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: theme.colorScheme.primary,
                            foregroundColor: theme.colorScheme.onPrimary,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: const Text('Add'),
                        ),
                      ),
                    ],
                  ),
                  if (_otherParticipants.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: _otherParticipants.map((p) {
                        return Chip(
                          label: Text(p),
                          onDeleted: () =>
                              setState(() => _otherParticipants.remove(p)),
                        );
                      }).toList(),
                    ),
                  ],
                  const SizedBox(height: 6),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Create linked Group Expense tracker (₹)'),
                    subtitle: const Text(
                      'Split trip or function costs right from this chat',
                      style: TextStyle(fontSize: 12),
                    ),
                    value: _linkGroupExpenses,
                    onChanged: (v) => setState(() => _linkGroupExpenses = v),
                  ),
                ],

                const SizedBox(height: 18),
                AntigravitySpringButton(
                  onTap: _submit,
                  child: Container(
                    height: 52,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      color: theme.colorScheme.primary,
                    ),
                    child: Text(
                      'Start Chat',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.onPrimary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
