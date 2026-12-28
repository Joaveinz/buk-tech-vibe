class_name Web
extends RefCounted
## The few things that only exist in the browser build: reading the page address and query,
## finding out which system the visitor uses, and publishing a read-only status object
## (window.__grove) that automated browser tests look at. Every function is safe to call on desktop.


static func available() -> bool:
	return OS.has_feature("web")


## Only the public page address travels through the game, never a code or key.
static func activation_url(value: Variant) -> String:
	if not value is String:
		return ""
	var url: String = value.strip_edges().trim_suffix("/")
	if url == "http://127.0.0.1:9183":
		return url
	var allowed := RegEx.create_from_string("^https://[a-z0-9-]+(?:[.][a-z0-9-]+)+(?:/[a-z0-9-]+)*$")
	return url if url.length() <= 255 and allowed.search(url) != null else ""


## ?name=Ana  ->  query("name") == "Ana"
static func query(key: String) -> String:
	if not available():
		return ""
	var v: Variant = JavaScriptBridge.eval("new URLSearchParams(window.location.search).get('%s') || ''" % key, true)
	return str(v)


## "192.168.1.20:9080": where the page came from, which is where the server is.
static func origin_host() -> String:
	if not available():
		return ""
	return str(JavaScriptBridge.eval("window.location.host", true))


static func is_https() -> bool:
	return available() and str(JavaScriptBridge.eval("window.location.protocol", true)) == "https:"


static func user_os() -> String:
	if not available():
		return ""
	var ua := str(JavaScriptBridge.eval("navigator.userAgent", true))
	if "Windows" in ua:
		return "windows"
	if "Mac" in ua:
		return "macos"
	return "linux"


static func publish(state: Dictionary) -> void:
	if available():
		JavaScriptBridge.eval("window.__grove = %s;" % JSON.stringify(state), true)
