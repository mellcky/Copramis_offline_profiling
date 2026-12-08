import 'package:material_ui/material_ui.dart';

import '../../../../shared/widgets/forms/custom_text_field.dart';

class StockTraceDetailsSection extends StatelessWidget {
  const StockTraceDetailsSection({
    super.key,
    required this.notesController,
    required this.eventDateLabel,
    required this.onPickDate,
  });

  final TextEditingController notesController;
  final String eventDateLabel;
  final VoidCallback onPickDate;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        InkWell(
          onTap: onPickDate,
          borderRadius: BorderRadius.circular(12),
          child: InputDecorator(
            decoration: const InputDecoration(
              labelText: 'Event Date',
              prefixIcon: Icon(Icons.calendar_today_outlined),
            ),
            child: Text(eventDateLabel),
          ),
        ),
        const SizedBox(height: 12),
        CustomTextField(
          controller: notesController,
          labelText: 'Notes',
          maxLines: 4,
          keyboardType: TextInputType.multiline,
          textInputAction: TextInputAction.newline,
        ),
      ],
    );
  }
}
