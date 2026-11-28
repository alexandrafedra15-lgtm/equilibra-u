import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/state/app_state.dart';
import '../models/schedule_block.dart';
import '../../../core/widgets/animated_widgets.dart';

class ScheduleScreen extends StatefulWidget {
  final AppState appState;

  const ScheduleScreen({super.key, required this.appState});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen>
    with SingleTickerProviderStateMixin {
  int _selectedDayIndex = 0;
  final List<String> _days = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];
  late AnimationController _listCtrl;

  @override
  void initState() {
    super.initState();
    // Start on current weekday (0=Mon … 6=Sun)
    final w = DateTime.now().weekday - 1;
    _selectedDayIndex = w.clamp(0, 6);
    _listCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 400));
    _listCtrl.forward();
  }

  @override
  void dispose() {
    _listCtrl.dispose();
    super.dispose();
  }

  void _onDayChanged(int index) {
    _listCtrl.forward(from: 0);
    setState(() => _selectedDayIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final dayBlocks = widget.appState.scheduleBlocks
        .where((b) => b.dayIndex == _selectedDayIndex)
        .toList();

    return Scaffold(
      backgroundColor: AppTheme.bgSand,
      appBar: AppBar(
        title: const Text('Horario'),
        actions: [
          IconButton(
            tooltip: 'Añadir clase o bloque',
            icon: const Icon(Icons.add_circle_outline_rounded, color: AppTheme.primary),
            onPressed: () => _showAddBlockModal(context),
          ),
        ],
      ),
      floatingActionButton: BounceTap(
        onTap: () => _showAddBlockModal(context),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          decoration: BoxDecoration(
            color: AppTheme.primary,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: AppTheme.primary.withOpacity(0.35),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.add, color: Colors.white, size: 20),
              const SizedBox(width: 6),
              Text(
                'Añadir al Horario',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
      body: Column(
        children: [
          // ── Day selector pills ──────────────────────────────────────
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: List.generate(_days.length, (index) {
                final isSelected = index == _selectedDayIndex;
                final blocksCount = widget.appState.scheduleBlocks
                    .where((b) => b.dayIndex == index)
                    .length;

                return BounceTap(
                  onTap: () => _onDayChanged(index),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeOut,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppTheme.tint(AppTheme.leaf)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: [
                        Text(
                          _days[index],
                          style: Theme.of(context).textTheme.labelLarge?.copyWith(
                            fontSize: 12,
                            color: isSelected
                                ? AppTheme.textPrimary
                                : AppTheme.textSecondary,
                            fontWeight: isSelected
                                ? FontWeight.w700
                                : FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 4),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          width: 5,
                          height: 5,
                          decoration: BoxDecoration(
                            color: blocksCount > 0
                                ? (isSelected
                                    ? AppTheme.primary
                                    : AppTheme.leaf)
                                : Colors.transparent,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),

          // ── Schedule blocks ─────────────────────────────────────────
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              transitionBuilder: (child, anim) => FadeTransition(
                opacity: anim,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0.04, 0),
                    end: Offset.zero,
                  ).animate(anim),
                  child: child,
                ),
              ),
              child: dayBlocks.isEmpty
                  ? _buildEmptyState(key: ValueKey(_selectedDayIndex))
                  : ListView.builder(
                      key: ValueKey(_selectedDayIndex),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTheme.screenPaddingHorizontal,
                        vertical: 12,
                      ),
                      itemCount: dayBlocks.length,
                      itemBuilder: (context, index) {
                        return FadeSlideIn(
                          delay: Duration(milliseconds: 50 * index),
                          child: _buildScheduleCard(dayBlocks[index]),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState({Key? key}) {
    return Center(
      key: key,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.calendar_today_rounded,
            size: 48,
            color: AppTheme.iconInactive,
          ),
          const SizedBox(height: 14),
          Text(
            'Sin clases este día',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Día libre para avanzar o descansar.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 20),
          BounceTap(
            onTap: () => _showAddBlockModal(context),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                color: AppTheme.tint(AppTheme.primary),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.add, size: 16, color: AppTheme.primary),
                  const SizedBox(width: 6),
                  Text(
                    'Agregar clase',
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: AppTheme.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScheduleCard(ScheduleBlock block) {
    return BounceTap(
      onTap: () {},
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Time column
            SizedBox(
              width: 56,
              child: Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      block.startTime,
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        fontSize: 12,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    Text(
                      block.endTime,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            // Block card
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(AppTheme.cardRadius),
                  border: Border(
                    left: BorderSide(color: block.color, width: 4),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 24,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: block.color.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            block.typeLabel.toUpperCase(),
                            style: TextStyle(
                              fontFamily: AppTheme.fontSans,
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              color: block.color,
                            ),
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          icon: const Icon(Icons.delete_outline_rounded,
                              size: 18, color: AppTheme.iconInactive),
                          onPressed: () {
                            widget.appState.deleteScheduleBlock(block.id);
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      block.title,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    if (block.location.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.location_on_outlined,
                              size: 13, color: AppTheme.iconInactive),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              block.location,
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddBlockModal(BuildContext context) {
    final titleController = TextEditingController();
    final locationController = TextEditingController();
    int selectedDay = _selectedDayIndex;
    String startTime = '08:00';
    String endTime = '10:00';
    ScheduleType selectedType = ScheduleType.clase;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surfaceCard,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
                left: AppTheme.screenPaddingHorizontal,
                right: AppTheme.screenPaddingHorizontal,
                top: 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Añadir Bloque al Horario',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 14),

                    // Day picker
                    Text('Día',
                        style: AppTheme.sectionTitleStyle),
                    const SizedBox(height: 8),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: List.generate(_days.length, (i) {
                          final isSel = i == selectedDay;
                          return Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: ChoiceChip(
                              label: Text(_days[i]),
                              selected: isSel,
                              selectedColor: AppTheme.tint(AppTheme.primary),
                              labelStyle: TextStyle(
                                color: isSel
                                    ? AppTheme.primary
                                    : AppTheme.textSecondary,
                                fontWeight: isSel
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                              ),
                              onSelected: (val) {
                                if (val) {
                                  setModalState(() => selectedDay = i);
                                }
                              },
                            ),
                          );
                        }),
                      ),
                    ),
                    const SizedBox(height: 14),

                    TextField(
                      controller: titleController,
                      decoration: const InputDecoration(
                        labelText: 'Nombre de la materia o actividad',
                        hintText: 'Ej: CS-201: Algoritmos',
                      ),
                    ),
                    const SizedBox(height: 10),

                    TextField(
                      controller: locationController,
                      decoration: const InputDecoration(
                        labelText: 'Aula / Pabellón / Link Virtual (opcional)',
                        hintText: 'Ej: Aula 402 o Zoom',
                      ),
                    ),
                    const SizedBox(height: 10),

                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: startTime,
                            decoration:
                                const InputDecoration(labelText: 'Inicio'),
                            items: [
                              '07:00','08:00','09:00','10:00','11:00','12:00',
                              '13:00','14:00','15:00','16:00','17:00','18:00',
                              '19:00','20:00'
                            ]
                                .map((t) => DropdownMenuItem(
                                    value: t, child: Text(t)))
                                .toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setModalState(() => startTime = val);
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: endTime,
                            decoration:
                                const InputDecoration(labelText: 'Fin'),
                            items: [
                              '08:00','09:00','10:00','11:00','12:00','13:00',
                              '14:00','15:00','16:00','17:00','18:00','19:00',
                              '20:00','21:00','22:00'
                            ]
                                .map((t) => DropdownMenuItem(
                                    value: t, child: Text(t)))
                                .toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setModalState(() => endTime = val);
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    DropdownButtonFormField<ScheduleType>(
                      initialValue: selectedType,
                      decoration:
                          const InputDecoration(labelText: 'Tipo de bloque'),
                      items: const [
                        DropdownMenuItem(
                            value: ScheduleType.clase,
                            child: Text('Clase Universitaria')),
                        DropdownMenuItem(
                            value: ScheduleType.estudio,
                            child: Text('Estudio Focalizado')),
                        DropdownMenuItem(
                            value: ScheduleType.ejercicio,
                            child: Text('Ejercicio Físico')),
                        DropdownMenuItem(
                            value: ScheduleType.descanso,
                            child: Text('Almuerzo / Descanso')),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          setModalState(() => selectedType = val);
                        }
                      },
                    ),

                    const SizedBox(height: 20),

                    BounceTap(
                      onTap: () {
                        if (titleController.text.trim().isNotEmpty) {
                          Color blockColor = AppTheme.primary;
                          if (selectedType == ScheduleType.estudio) {
                            blockColor = AppTheme.primaryDark;
                          }
                          if (selectedType == ScheduleType.ejercicio) {
                            blockColor = AppTheme.movement;
                          }
                          if (selectedType == ScheduleType.descanso) {
                            blockColor = AppTheme.leaf;
                          }

                          widget.appState.addScheduleBlock(
                            ScheduleBlock(
                              id: DateTime.now()
                                  .millisecondsSinceEpoch
                                  .toString(),
                              dayIndex: selectedDay,
                              title: titleController.text.trim(),
                              location: locationController.text.trim(),
                              startTime: startTime,
                              endTime: endTime,
                              type: selectedType,
                              color: blockColor,
                            ),
                          );

                          Navigator.of(context).pop();
                          setState(() => _selectedDayIndex = selectedDay);
                        }
                      },
                      child: Container(
                        height: 48,
                        decoration: BoxDecoration(
                          color: AppTheme.primary,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          'Guardar Bloque (+25 XP)',
                          style: Theme.of(context).textTheme.labelLarge?.copyWith(
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
