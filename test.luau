--!strict
--!optimize 2
-- xonae

-- dependencies
local Result = require("./src")
local process = require("@lute/process")

-- variables
local failed = false
local ok: Result.Result<string, any> = Result.ok("ok")
local err: Result.Result<any, string> = Result.err("err")

-- functions

local function test(name: string, callback: () -> (boolean, string?))
    local success, reason = callback()
    if success then
        print(name, "OK")
    else
        print(`{name} FAIL {reason}`)
        failed = true
    end
end

-- tests

test("Results are created successfully", function ()
    -- ok results
    if not (ok._ok == "ok" and ok._success and ok._err == nil) then
        return false, "OK result was not correct"
    end

    if not Result.isOk(ok) then
        return false, "OK result was not considered OK"
    end

    if not table.isfrozen(ok) then
        return false, "OK result was not frozen"
    end

    -- err results
    if not (err._err == "err" and not err._success and err._ok == nil) then
        return false, "ERR result was not correct"
    end

    if not Result.isErr(err) then
        return false, "ERR result was not considered ERR"
    end

    if not table.isfrozen(err) then
        return false, "ERR result was not frozen"
    end

    return true
end)

test("Results are unwrapped successfully", function ()
    -- ok results
    if not pcall(Result.unwrap, ok) then
        return false, "OK result did not unwrap successfully"
    end

    if pcall(Result.unwrapErr, ok) then
        return false, "OK result passed unwrapErr"
    end

    if Result.unwrap(ok) ~= "ok" then
        return false, "OK result did not unwrap intended value"
    end

    local expectOkSuccess, expectOkResult = pcall(Result.expect, ok, "never")
    if not expectOkSuccess then
        return false, "OK result did not expect successfully"
    end

    if expectOkResult ~= "ok" then
        return false, "OK expected result was not intended value"
    end

    -- err results
    if pcall(Result.unwrap, err) then
        return false, "ERR result passed unwrap"
    end

    if not pcall(Result.unwrapErr, err) then
        return false, "ERR result did not unwrapErr successfully"
    end

    if Result.unwrapErr(err) ~= "err" then
        return false, "ERR result did not unwrap intended value"
    end

    local expectErrSuccess, expectErrResult = pcall(Result.expect, err, "never")
    if expectErrSuccess then
        return false, "ERR result did expected successfully"
    end

    if expectErrResult ~= "never: err" then
        return false, "ERR expected result was not intended value"
    end

    -- unwrapOr
    if Result.unwrapOr(ok, "never") ~= "ok" then
        return false, "OK result did not unwrapOr into intended value"
    end

    if Result.unwrapOr(err, "always") ~= "always" then
        return false, "ERR result did not unwrapor into intended value"
    end

    -- unwrapOrElse
    if Result.unwrapOrElse(ok, function () return "never" end) ~= "ok" then
        return false, "OK result did not unwrapOrElse into intended value"
    end

    if Result.unwrapOrElse(err, function () return "always" end) ~= "always" then
        return false, "ERR result did not unwrapOrElse into intended value"
    end

    return true
end)

test("Results are correctly nullable", function ()
    if Result.asNullable(ok) ~= "ok" then
        return false, "OK result asNullable did not return intended value"
    end

    if Result.asNullable(err) ~= nil then
        return false, "ERR result asNullable did not return nil"
    end

    return true
end)

test("Results are correctly matched", function ()
    if Result.match(
        ok,
        function (value: string)
            if value ~= "ok" then
                return 1
            end

            return 0
        end,
        function ()
            return 1
        end
    ) ~= 0 then
        return false, "OK result did not match correctly"
    end

    if Result.match(
        err,
        function ()
            return 1
        end,
        function (value: string)
            if value ~= "err" then
                return 1
            end

            return 0
        end
    ) ~= 0 then
        return false, "ERR result did not match correctly"
    end

    return true
end)

test("Results are correctly inspected", function ()
    local okOut: number
    local errOut: number

    -- ok results
    if Result.inspect(ok, function (value: string)
        okOut = value == "ok" and 0 or 1
    end) ~= ok then
        return false, "OK inspect result did not return OK result"
    end

    if Result.inspectErr(ok, function ()
        okOut = 1
    end) ~= ok then
        return false, "OK inspectErr result did not return OK result"
    end

    if okOut ~= 0 then
        return false, "OK result did not match intended value"
    end

    -- err results
    if Result.inspect(err, function ()
        errOut = 1
    end) ~= err then
        return false, "ERR inspect result did not return ERR result"
    end

    if Result.inspectErr(err, function (value: string)
        errOut = value == "err" and 0 or 1
    end) ~= err then
        return false, "ERR inspectErr result did not return ERR result"
    end

    if errOut ~= 0 then
        return false, "ERR result did not match intended value"
    end

    return true
end)

test("Results are correctly mapped", function ()
    -- ok results
    local okMap = Result.map(ok, function (value: string)
        return value == "ok" and "superOK" or "never"
    end)
    local okMapErr = Result.mapErr(ok, function ()
        return "never"
    end)
    if okMap == ok then
        return false, "OK map result did not return new result"
    end

    if Result.unwrap(okMap) ~= "superOK" then
        return false, "OK map result did not contain new value"
    end

    if okMapErr ~= ok then
        return false, "OK mapErr result did not return OK result"
    end

    if Result.unwrap(okMapErr) ~= "ok" then
        return false, "OK mapErr result did not contain old value"
    end

    -- err results
    local errMap = Result.map(err, function ()
        return "never"
    end)
    local errMapErr = Result.mapErr(err, function (value: string)
        return value == "err" and "superERR" or "never"
    end)
    if errMap ~= err then
        return false, "ERR map result did not return ERR result"
    end

    if Result.unwrapErr(errMap) ~= "err" then
        return false, "ERR map result did not contain old value"
    end

    if errMapErr == err then
        return false, "ERR mapErr result did not return new result"
    end

    if Result.unwrapErr(errMapErr) ~= "superERR" then
        return false, "ERR mapErr result did not contain new value"
    end

    return true
end)

test("Results are chained correctly", function ()
    local okThen = Result.andThen(ok, function (value: string)
        return Result.ok(#value)
    end)
    local okThenErr = Result.andThen(ok, function ()
        return Result.err("failed")
    end)
    local errThen = Result.andThen(err, function ()
        return Result.ok("never")
    end)
    if Result.unwrap(okThen) ~= 2 then
        return false, "OK andThen result did not contain new value"
    end

    if Result.unwrapErr(okThenErr) ~= "failed" then
        return false, "OK andThen result did not contain new ERR value"
    end

    if errThen ~= err then
        return false, "ERR andThen result did not return ERR result"
    end

    local calls = 0
    local function pass(value: string)
        calls += 1

        return Result.ok(`{value}!`)
    end
    local function fail(_: string)
        calls += 1

        return Result.err("failed")
    end

    if Result.unwrap(Result.chain(ok, pass, pass)) ~= "ok!!" then
        return false, "OK chain result did not contain new value"
    end

    if calls ~= 2 then
        return false, "OK chain did not run every step"
    end

    calls = 0
    if Result.unwrapErr(Result.chain(ok, pass, fail, pass)) ~= "failed" then
        return false, "OK chain result did not contain ERR value"
    end

    if calls ~= 2 then
        return false, "OK chain did not stop on ERR result"
    end

    calls = 0
    if Result.chain(err, pass) ~= err then
        return false, "ERR chain result did not return ERR result"
    end

    if calls ~= 0 then
        return false, "ERR chain ran a step"
    end

    if Result.chain(ok) ~= ok then
        return false, "OK chain result with no steps did not return OK result"
    end

    return true
end)

-- exit
process.exit(if failed then 1 else 0)