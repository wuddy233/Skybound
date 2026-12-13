-- Inject the store and clock so tests never need API access.
local economy=require(script.Parent:WaitForChild("Economy"))
local Data={}
local lease=180

function Data.new(store,clock,waitFor)
    local data={}
    local function update(userId,token,snapshot,release)
        local key="User_"..userId
        local reason
        for attempt=1,3 do
            local ok,result=pcall(function()
                return store:UpdateAsync(key,function(old)
                    reason=nil
                    if old==nil and not snapshot then old={profile=economy.new()} end
                    if type(old)~="table" or not economy.valid(old.profile) then
                        reason="invalid"
                        return nil
                    end
                    if snapshot then
                        if old.owner~=token then
                            -- An earlier release may have committed before a transport error.
                            reason=release and old.released==token and "released" or "lost"
                            return nil
                        end
                    elseif old.owner and old.owner~=token and (old.expires or 0)>clock() then
                        reason="busy"
                        return nil
                    end
                    local entry={profile=snapshot or old.profile}
                    if release then
                        entry.released=token
                    else
                        entry.owner,entry.expires=token,clock()+lease
                    end
                    return entry,{userId}
                end)
            end)
            if ok and result then return result.profile end
            if ok and reason=="released" then return snapshot end
            if not ok then reason="offline" end
            if reason~="offline" and reason~="busy" then break end
            if attempt<3 then waitFor(attempt*2) end
        end
        return nil,reason or "offline"
    end
    function data.load(userId,token)
        local profile,reason=update(userId,token)
        if profile then return economy.snapshot(profile) end
        return nil,reason
    end
    function data.save(userId,token,profile,release)
        if not economy.valid(profile) then return false,"invalid" end
        local result,reason=update(userId,token,economy.snapshot(profile),release)
        return result~=nil,reason
    end
    return data
end
return Data
