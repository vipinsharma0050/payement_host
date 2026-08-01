
import json
from pathlib import Path
CONFIG=json.loads(Path("config/config.json").read_text())
