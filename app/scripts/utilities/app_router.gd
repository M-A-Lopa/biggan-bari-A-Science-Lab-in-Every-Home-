extends RefCounted
## Picks the home screen for the signed-in account.
## Teachers and admins get the teacher dashboard; everyone else gets the student dashboard.

const STUDENT_DASHBOARD := "res://scenes/dashboard/student_dashboard.tscn"
const TEACHER_DASHBOARD := "res://scenes/dashboard/teacher_dashboard.tscn"


static func is_teacher_role(role: String) -> bool:
	return role == "teacher" or role == "admin"


## Returns "" while a teacher sign-up is still waiting for admin approval.
static func dashboard_for_profile(profile: Dictionary) -> String:
	var role := str(profile.get("role", "student"))
	if is_teacher_role(role):
		return TEACHER_DASHBOARD
	if role == "pending":
		return ""
	return STUDENT_DASHBOARD


static func current_dashboard() -> String:
	var ml := Engine.get_main_loop()
	if not (ml is SceneTree):
		return STUDENT_DASHBOARD
	var db: Node = (ml as SceneTree).root.get_node_or_null("LocalDB")
	if db == null:
		return STUDENT_DASHBOARD
	var profile: Dictionary = db.call("get_profile")
	return dashboard_for_profile(profile)
