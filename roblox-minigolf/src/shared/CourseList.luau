-- Alle Kurse in Reihenfolge. Neue Kurse hier eintragen.
local function child(parent: Instance, name: string): Instance
	return parent:FindFirstChild(name) or parent:WaitForChild(name)
end

local Courses = child(script.Parent, "Courses")

local list = {}
for _, name in { "Tropical", "Brainrot", "Coast", "Dino", "Candy", "Winter", "Western", "Space", "Haunted", "Volcano" } do
	table.insert(list, require(child(Courses, name)))
end

table.sort(list, function(a, b)
	return a.order < b.order
end)

local CourseList = { list = list, byId = {} }
for _, course in list do
	CourseList.byId[course.id] = course
end

function CourseList.get(id)
	return CourseList.byId[id]
end

function CourseList.count()
	return #list
end

return CourseList
