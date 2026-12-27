// Xen Remote Desktop: defaults and the trusted-device list.
// Developer: Claude AI | Owner: Ubaid UR Rehman | Company: UR Frequency
use hbb_common::{config, config::Config, log};
use serde_json::{json, Map, Value};

pub const OPTION_TRUSTED: &str = "xen-trusted";
pub const OPTION_BLOCKED: &str = "xen-blocked";

/// Local-network friendly defaults. Users can still change each of them in Settings.
pub fn apply_defaults() {
    // On Windows the app is installed, run as a service and shown as "XenRemote"
    // (letters only, as RustDesk requires). Linux and Android keep the internal
    // name because their packages use it for file paths.
    #[cfg(windows)]
    {
        let mut n = config::APP_NAME.write().unwrap();
        if *n == "RustDesk" {
            *n = "XenRemote".to_owned();
        }
    }
    let mut d = config::DEFAULT_SETTINGS.write().unwrap();
    for (k, v) in [
        ("verification-method", "use-permanent-password"),
        ("approve-mode", "password"),
        ("direct-server", "Y"),
        ("enable-lan-discovery", "Y"),
    ] {
        d.entry(k.to_owned()).or_insert_with(|| v.to_owned());
    }
}

fn blocked() -> Vec<String> {
    serde_json::from_str::<Vec<String>>(&Config::get_option(OPTION_BLOCKED)).unwrap_or_default()
}

/// A device the host removed may not connect, even with the right password, until it is allowed again.
pub fn is_blocked(id: &str) -> bool {
    !id.is_empty() && blocked().iter().any(|x| x == id)
}

/// Called after a correct password: adds the device to the list shown in Settings.
pub fn remember(id: &str, name: &str) {
    if id.is_empty() {
        return;
    }
    let mut map = serde_json::from_str::<Map<String, Value>>(&Config::get_option(OPTION_TRUSTED))
        .unwrap_or_default();
    let now = hbb_common::get_time() / 1000;
    let added = map
        .get(id)
        .and_then(|v| v.get("added"))
        .and_then(|v| v.as_i64())
        .unwrap_or(now);
    map.insert(id.to_owned(), json!({ "name": name, "added": added, "last": now }));
    match serde_json::to_string(&Value::Object(map)) {
        Ok(s) => Config::set_option(OPTION_TRUSTED.to_owned(), s),
        Err(e) => log::error!("xen: failed to save trusted devices: {e}"),
    }
}
