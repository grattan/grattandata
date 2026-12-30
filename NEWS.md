# grattandata 0.2.0
* The Grattan data warehouse has moved from Dropbox to OneDrive. `grattandata`
now finds the warehouse in the folders OneDrive syncs to, on a Mac or a PC.
If it's synced somewhere unusual, set the `R_GRATTANDATA_WAREHOUSE`
environment variable to the path of its `Microdata` folder.
* New `get_warehouse_location()` and `check_warehouse_access()`.
`check_dropbox_access()` is deprecated, and `get_dropbox_location()` is
defunct.
* `read_microdata()` can save and load fast-loading copies as `.parquet` files
as well as `.fst` files, with `write_fast = "parquet"`.
* `read_microdata()` no longer saves a fast-loading copy unless asked to with
`write_fast = "fst"` or `write_fast = "parquet"`. `write_fst` is deprecated.
* Files in `fst` and `parquet` folders are no longer found by
`find_filename()` unless you ask for that extension, so a file and its
fast-loading copy no longer count as two matches.
* Data stored elsewhere with `add_microdata_location()` can be read without
access to the warehouse.

# grattandata 0.1.2
* GitHub Actions is now used rather than Travis-CI for continuous integration
(automated package testing)
* add_microdata_location() allows a user to load files not stored in the Grattan
data warehouse using the `read_microdata()` function.

# grattandata 0.1.1
* `read_microdata()` now has the option of loading .fst files, which 
are created when loading non-fst files
* more informative error message is given when no matches are found, 
suggesting possible matches

# grattandata 0.1
* `read_microdata()` is now a stable function, ready for use.