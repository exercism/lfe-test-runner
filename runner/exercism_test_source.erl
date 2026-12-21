-module(exercism_test_source).
-export([unskip/0]).

-include_lib("kernel/include/file.hrl").

unskip() ->
    case lists:filtermap(fun unskipped_forms/1, filelib:wildcard("test/*.lfe")) of
        [] ->
            ok;
        Rewrites ->
            WorkDir = os:getenv("EXERCISM_WORK_DIR"),
            {ok, #file_info{type = Type}} = file:read_link_info("test"),
            materialize_test_directory(Type, WorkDir),
            lists:foreach(fun({File, Forms}) -> replace_test_file(File, Forms, WorkDir) end, Rewrites)
    end.

unskipped_forms(File) ->
    case lfe_io:read_file(File) of
        {ok, Forms} ->
            case [unskip_form(Form) || Form <- Forms] of
                Forms -> false;
                Unskipped -> {true, {File, Unskipped}}
            end;
        {error, _} ->
            false
    end.

unskip_form([deftestskip | Definition]) ->
    [deftest | Definition];
unskip_form(Form) ->
    Form.

materialize_test_directory(directory, _WorkDir) ->
    ok;
materialize_test_directory(symlink, WorkDir) ->
    {ok, Target} = file:read_link("test"),
    SourceDir = filename:absname(Target),
    {ok, Entries} = file:list_dir(SourceDir),
    StagedDir = filename:join(WorkDir, "test-directory"),
    ok = file:make_dir(StagedDir),
    %% Keep relative child links anchored at their original directory.
    lists:foreach(fun(Entry) ->
        ok = file:make_symlink(filename:join(SourceDir, Entry), filename:join(StagedDir, Entry))
    end, Entries),
    ok = file:delete("test"),
    ok = file:rename(StagedDir, "test").

replace_test_file(File, Forms, WorkDir) ->
    %% Rename the staged file over the copied entry, including when it is a link.
    StagedFile = filename:join(WorkDir, "unskipped-" ++ filename:basename(File)),
    Text = [[lfe_io:print1(Form), $\n] || Form <- Forms],
    ok = file:write_file(StagedFile, unicode:characters_to_binary(Text)),
    ok = file:rename(StagedFile, File).
