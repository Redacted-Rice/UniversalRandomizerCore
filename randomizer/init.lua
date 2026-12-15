--- main entry point for the randomizer library
-- provides lightweight wrappers for creating lists and groups
-- and universal randomization helpers
-- @module randomizer

local utils = require("randomizer.utils")
local List = require("randomizer.list")
local Group = require("randomizer.group")
local Pool = require("randomizer.pool")
local KeyedPools = require("randomizer.keyedpools")
-- Ensure logger stub or host bridge is available before modules that log
require("randomizer.logger")
local changedetector = require("randomizer.changedetector")

local randomizer = {}
randomizer._VERSION = "0.9.0"
randomizer._DESCRIPTION =
    "Lua based randomization functions to support randomizing arbitrary lists of objects and their parameters"

--- set random seed for reproducibility
-- @function setSeed
randomizer.setSeed = utils.setSeed

--- uniform integer in [lo, hi] (uses seeded generator after setSeed)
-- @function randomInRange
randomizer.randomInRange = utils.randomInRange

--- check if object is a list instance
-- @function isList
randomizer.isList = utils.isList

--- check if object is a group instance
-- @function isGroup
randomizer.isGroup = utils.isGroup

--- check if object is a pool instance
-- @function isPool
randomizer.isPool = utils.isPool

--- check if object is a keyed pools instance
-- @function isKeyedPools
randomizer.isKeyedPools = utils.isKeyedPools

--- create a new list from a table, or a deep copy of an existing List
-- @function list
randomizer.list = List.new

--- create a new group from a table of lists, or a deep copy of an existing Group
-- @function group
randomizer.group = Group.new

--- create a stateful pool for incremental draws
-- @function pool
randomizer.pool = Pool.new

--- create keyed pools from a group or map of pool sources
-- @function keyedPools
randomizer.keyedPools = KeyedPools.new

--- create a group by grouping items based on a field or function
-- @function groupBy
randomizer.groupBy = Group.groupBy

--- create a group by grouping on one field and extracting another
-- @function groupFromField
randomizer.groupFromField = Group.fromField

--- randomize wrapper that handles calling list or group userandomize based on pool type
-- also handles native lua tables
-- @param toRandomize table of items to randomize
-- @param pool list group or table to use as pool
-- @param ... additional arguments passed to userandomize
-- @return the modified toRandomize table
function randomizer.randomize(toRandomize, pool, ...)
    assert(type(toRandomize) == "table", "Expected table for toRandomize, got " .. type(toRandomize))

    if utils.isList(pool) or utils.isGroup(pool) then
        return pool:useToRandomize(toRandomize, ...)
    elseif type(pool) == "table" then
        return List.new(pool):useToRandomize(toRandomize, ...)
    else
        error("Expected List, Group, or table for pool, got " .. type(pool))
    end
end

--- list class
-- @field List
randomizer.List = List

--- group class
-- @field Group
randomizer.Group = Group

--- stateful pool class for incremental draws
-- @field Pool
randomizer.Pool = Pool

--- keyed map of pools for incremental draws
-- @field KeyedPools
randomizer.KeyedPools = KeyedPools

--- change detector module which can be used to detect and log changes to objects
-- Triggering snapshots and change detection must be called when desired. This is not
-- automatically triggered by the randomizer.
-- @field changedetector
randomizer.changedetector = changedetector

local datatable = require("randomizer.datatable")

--- data table module for formatting object lists as ASCII tables
-- @field datatable
randomizer.datatable = datatable

return randomizer
