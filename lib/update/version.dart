/// A plain `major.minor.patch` version; pre-release tags are not accepted.
class AppVersion implements Comparable<AppVersion> {
  AppVersion(this.major, this.minor, this.patch);

  static AppVersion? tryParse(String s) {
    final m = RegExp(r'^v?(\d+)\.(\d+)\.(\d+)$').firstMatch(s.trim());
    if (m == null) return null;
    final parts = [for (var i = 1; i <= 3; i++) int.tryParse(m[i]!)];
    if (parts.any((p) => p == null || p > 1 << 31)) return null;
    return AppVersion(parts[0]!, parts[1]!, parts[2]!);
  }

  final int major, minor, patch;

  @override
  int compareTo(AppVersion other) {
    if (major != other.major) return major.compareTo(other.major);
    if (minor != other.minor) return minor.compareTo(other.minor);
    return patch.compareTo(other.patch);
  }

  bool operator >(AppVersion other) => compareTo(other) > 0;

  @override
  bool operator ==(Object other) => other is AppVersion && compareTo(other) == 0;

  @override
  int get hashCode => Object.hash(major, minor, patch);

  @override
  String toString() => '$major.$minor.$patch';
}
