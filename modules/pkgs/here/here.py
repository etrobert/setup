import gi

gi.require_version("Geoclue", "2.0")
from gi.repository import Geoclue  # noqa: E402

simple = Geoclue.Simple.new_sync("here", Geoclue.AccuracyLevel.EXACT, None)
location = simple.get_location()
print(f"{location.props.latitude},{location.props.longitude}")
