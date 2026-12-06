import '../models/group.dart';
import '../models/section.dart';

/// A section a template starts a group with.
///
/// No emoji: a section gets one only if somebody chooses it. A template
/// that handed out 🗓️ and 🎒 was choosing on everyone's behalf.
class TemplateSection {
  const TemplateSection(this.name, this.sortMode);

  final String name;
  final SortMode sortMode;
}

const _couple = <TemplateSection>[
  TemplateSection('Things to do together', SortMode.manual),
  TemplateSection('Movies to watch', SortMode.manual),
  TemplateSection('Songs to listen', SortMode.manual),
  TemplateSection('Travel places', SortMode.manual),
  TemplateSection('Dream places', SortMode.manual),
];

const _trip = <TemplateSection>[
  TemplateSection('Itinerary', SortMode.time),
  TemplateSection('Packing list', SortMode.manual),
  TemplateSection('Places to eat', SortMode.manual),
  TemplateSection('Budget notes', SortMode.manual),
];

const _party = <TemplateSection>[
  TemplateSection('Things to buy', SortMode.manual),
  TemplateSection("Who's bringing what", SortMode.manual),
  TemplateSection('Music playlist', SortMode.manual),
];

List<TemplateSection> sectionsForTemplate(GroupTemplate template) =>
    switch (template) {
      GroupTemplate.couple => _couple,
      GroupTemplate.trip => _trip,
      GroupTemplate.party => _party,
      GroupTemplate.custom => const <TemplateSection>[],
    };
