--!strict
-- Player data (saving/loading with DataStore). Owner: backend.
-- TODO: implement load on PlayerAdded, save on PlayerRemoving and BindToClose, with retries.

local DataService = {}

function DataService.start()
	print("[DataService] started")
end

return DataService
