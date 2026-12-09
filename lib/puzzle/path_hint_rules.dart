class PathHintRules {
  static int? nextCell(List<int> solution, List<int> activePath) {
    if (solution.length < 2) return null;
    if (activePath.isEmpty) return solution[1];

    var followsSolution = activePath.length <= solution.length;
    for (var index = 0; followsSolution && index < activePath.length; index++) {
      if (activePath[index] != solution[index]) followsSolution = false;
    }

    if (followsSolution) {
      return activePath.length < solution.length
          ? solution[activePath.length]
          : null;
    }
    return activePath.length > 1 ? activePath[activePath.length - 2] : null;
  }
}
