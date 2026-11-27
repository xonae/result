--!strict
--!optimize 2
-- xonae

--[[
    Result is a lightweight error handling library inspired by Rust's Result type.
]]

local Result = {}

-- types
export type Result<V, E> = {
    _success: boolean,
    _ok: V,
    _err: E,
}

-- api

--[[
    Returns an "ok" Result containing `ok`.
]]
function Result.ok<V>(ok: V): Result<V, any>
    return table.freeze({
        _success = true,
        _ok = ok,
    }) :: any
end

--[[
    Returns an "err" Result containing `err`.
]]
function Result.err<E>(err: E): Result<any, E>
    return table.freeze({
        _success = false,
        _err = err,
    }) :: any
end

--[[
    Returns a boolean indicating whether `result` is "ok".
]]
function Result.isOk<V, E>(result: Result<V, E>): boolean
    return result._success
end

--[[
    Returns a boolean indicating whether `result` is "err".
]]
function Result.isErr<V, E>(result: Result<V, E>): boolean
    return not result._success
end

--[[
    Returns the "ok" value of `result` if it's "ok", or throws an error with its "err" value.
]]
function Result.unwrap<V, E>(result: Result<V, E>): V
    if result._success then
        return result._ok
    else
        error(tostring(result._err), 2)
    end
end

--[[
    Returns the "err" value of `result` if it's "err", or throws an error.
]]
function Result.unwrapErr<V, E>(result: Result<V, E>): E
    if not result._success then
        return result._err
    else
        error("Result was OK", 2)
    end
end

--[[
    Returns the "ok" value of `result` if it's "ok", otherwise it returns `fallback`.
]]
function Result.unwrapOr<V, E>(result: Result<V, E>, fallback: V): V
    return if result._success then result._ok else fallback
end

--[[
    Returns the "ok" value of `result` if it's "ok", otherwise it runs `callback` and returns its output.
]]
function Result.unwrapOrElse<V, E>(result: Result<V, E>, callback: (err: E) -> V): V
    return if result._success then result._ok else callback(result._err)
end

--[[
    Returns the "ok" value of `result` if it's "ok", or throws an error with `msg`.
]]
function Result.expect<V, E>(result: Result<V, E>, msg: string): V
    if result._success then
        return result._ok
    else
        error(`{msg}: {tostring(result._err)}`, 2)
    end
end

--[[
    Returns the "ok" value of `result` if it's "ok", otherwise returns nil.
]]
function Result.asNullable<V, E>(result: Result<V, E>): V?
    return result._ok
end

--[[
    Runs `ok` if `result` is "ok", or `err` if `result` is "err", and returns the output.
]]
function Result.match<V, E, O>(result: Result<V, E>, ok: (ok: V) -> O, err: (err: E) -> O): O
    return if result._success then ok(result._ok) else err(result._err)
end

--[[
    Runs `callback` if `result` is "ok", then returns `result`.
]]
function Result.inspect<V, E>(result: Result<V, E>, callback: (ok: V) -> ()): Result<V, E>
    if result._success then
        callback(result._ok)
    end

    return result
end

--[[
    Runs `callback` if `result` is "err", then returns `result`.
]]
function Result.inspectErr<V, E>(result: Result<V, E>, callback: (err: E) -> ()): Result<V, E>
    if not result._success then
        callback(result._err)
    end

    return result
end

--[[
    Runs `callback` if result is "ok" and creates a new Result with its output, otherwise returns `result`.
]]
function Result.map<V, E, O>(result: Result<V, E>, callback: (ok: V) -> O): Result<O, E>
    if result._success then
        return Result.ok(callback(result._ok))
    end

    return result :: any
end

--[[
    Runs `callback` if result is "err" and creates a new Result with its output, otherwise returns `result`.
]]
function Result.mapErr<V, E, O>(result: Result<V, E>, callback: (err: E) -> O): Result<V, O>
    if not result._success then
        return Result.err(callback(result._err))
    end

    return result :: any
end

--[[
    Runs `callback` on `result` if it's "ok" and returns its output, otherwise returns `result`.
]]
function Result.andThen<V, E, O>(result: Result<V, E>, callback: (ok: V) -> Result<O, E>): Result<O, E>
    if result._success then
        return callback(result._ok)
    end

    return result :: any
end

--[[
    Chains all Results returned from callbacks in `...` together until an "err" Result is returned, or all steps succeed.
]]
function Result.chain<V, E>(result: Result<V, E>, ...: (ok: V) -> Result<V, E>): Result<V, E>
    local curr = result
    for i = 1, select("#", ...) do
        if not curr._success then
            break
        end

        local callback = select(i, ...)
        curr = callback(curr._ok)
    end

    return curr
end

-- export
return table.freeze(Result)