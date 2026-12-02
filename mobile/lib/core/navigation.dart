/// Role destinations shared by the shell and the home cards.
///
/// Screens pass these values instead of magic tab indices, so a card can never
/// silently open the wrong section when the tab order changes.
enum AppSection {
  overview,
  students,
  mentors,
  batches,
  courses,
  tasks,
  attendance,
  fees,
  profile,
}
