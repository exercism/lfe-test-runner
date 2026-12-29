-module(exercism_listener).
-behaviour(eunit_listener).

-export([start/1, init/1, handle_begin/3, handle_end/3, handle_cancel/3, terminate/2]).

start(Options) ->
    eunit_listener:start(?MODULE, Options).

init(_Options) ->
    {ok, Directory} = file:get_cwd(),
    #{directory => unicode:characters_to_binary(Directory), results => #{}}.

handle_begin(_Kind, _Data, State) ->
    State.

handle_end(test, Data, State) ->
    record_result(Data, test_result(proplists:get_value(status, Data)), State);
handle_end(group, _Data, State) ->
    State.

handle_cancel(test, Data, State) ->
    record_result(Data, error_result(proplists:get_value(reason, Data)), State);
handle_cancel(group, Data, State) ->
    State#{suite_error => format_term(proplists:get_value(reason, Data))}.

record_result(Data, Result, #{directory := Directory, results := Results} = State) ->
    case proplists:get_value(source, Data) of
        {Module, Function, 0} ->
            Key = {Module, atom_to_binary(Function)},
            Output = redact_directory(proplists:get_value(output, Data, []), Directory),
            State#{results := Results#{Key => with_output(Result, Output)}};
        Source ->
            State#{suite_error => format_term({unknown_test, Source})}
    end.

terminate({ok, _}, #{directory := Directory, suite_error := Message}) ->
    write_report(error_report(Message), Directory);
terminate({ok, _}, #{directory := Directory, results := Results}) ->
    Declarations = lists:flatmap(fun test_declarations/1, filelib:wildcard("test/*.lfe")),
    write_report(report(Declarations, Results), Directory);
terminate({error, Reason}, #{directory := Directory}) ->
    write_report(error_report(format_term(Reason)), Directory).

test_declarations(File) ->
    {ok, Forms} = lfe_io:read_file(File),
    case [{Module, Attributes} || [defmodule, Module | Attributes] <- Forms] of
        [{Module, Attributes} | _] ->
            Assignments = [{Name, TaskId}
                           || ['task-ids' | Entries] <- Attributes,
                              [Name, TaskId] <- Entries,
                              is_atom(Name), is_integer(TaskId)],
            TaskIds = maps:groups_from_list(fun({Name, _}) -> Name end,
                                            fun({_, TaskId}) -> TaskId end,
                                            lists:uniq(Assignments)),
            [{test_key(Module, Name), test_metadata(Name, Body, maps:get(Name, TaskIds, []))}
             || [deftest, Name | Body] <- Forms];
        [] ->
            []
    end.

test_metadata(Name, Body, MatchingTaskIds) ->
    Declaration = #{name => atom_to_binary(Name), test_code => test_code(Body)},
    case MatchingTaskIds of
        [TaskId] -> Declaration#{task_id => TaskId};
        _ -> Declaration
    end.

test_key(Module, Name) ->
    Function = binary:replace(atom_to_binary(Name), <<"-">>, <<"_">>, [global]),
    {Module, <<Function/binary, "_test">>}.

test_code(Body) ->
    unicode:characters_to_binary(lists:join($\n, [lfe_io:prettyprint1(Form) || Form <- Body])).

report(Declarations, Results) ->
    Keys = [Key || {Key, _} <- Declarations],
    case maps:without(Keys, Results) =:= #{} of
        true ->
            Missing = #{status => error, message => <<"Test did not run.">>},
            Tests = [maps:merge(Declaration, maps:get(Key, Results, Missing))
                     || {Key, Declaration} <- Declarations],
            suite_report(Tests);
        false ->
            error_report(<<"Some EUnit tests could not be matched to deftest declarations.">>)
    end.

suite_report([]) ->
    error_report(<<"No tests ran.">>);
suite_report([#{status := Status} = FirstTest | Rest] = Tests) ->
    case lists:all(fun(#{status := TestStatus}) -> TestStatus =:= Status end, Rest) of
        true when Status =:= error -> error_report(maps:get(message, FirstTest));
        true -> suite_report(Status, null, Tests);
        false -> suite_report(fail, null, Tests)
    end.

suite_report(Status, Message, Tests) ->
    #{version => #{features => { tests => [<<"results_per_test">>, <<"task_ids">>]}, status => Status, message => Message, tests => Tests}.

test_result(ok) ->
    #{status => pass};
test_result({error, {error, undef, [{Module, Function, ArgsOrArity, _} | _]}}) ->
    Arity = case ArgsOrArity of
        Args when is_list(Args) -> length(Args);
        _ -> ArgsOrArity
    end,
    Message = format_message("Undefined function ~p:~p/~B.", [Module, Function, Arity]),
    #{status => error, message => Message};
test_result({error, {error, {Assertion, Info} = Reason, _}}) when is_list(Info) ->
    case lists:member(Assertion, [assert, assertNot, assertEqual, assertNotEqual,
                                  assertMatch, assertNotMatch, assertException, assertNotException]) of
        true -> #{status => fail, message => assertion_message(Assertion, Info)};
        false -> error_result(Reason)
    end;
test_result({error, {_Class, Reason, _}}) ->
    error_result(Reason);
test_result(Reason) ->
    error_result(Reason).

assertion_message(Assertion, Info) ->
    Expression = proplists:get_value(expression, Info, ""),
    Actual = proplists:get_value(value, Info),
    case proplists:lookup(pattern, Info) of
        {pattern, Pattern} ->
            format_message("~p failed: ~ts~nPattern: ~ts~nActual: ~tp",
                           [Assertion, Expression, Pattern, Actual]);
        none ->
            Expected = proplists:get_value(expected, Info),
            format_message("~p failed: ~ts~nExpected: ~tp~nActual: ~tp",
                           [Assertion, Expression, Expected, Actual])
    end.

error_result(Reason) ->
    #{status => error, message => format_term(Reason)}.

error_report(Message) ->
    Prefix = lists:sublist(unicode:characters_to_list(Message), 65335),
    suite_report(error, unicode:characters_to_binary(Prefix), []).

with_output(Result, <<>>) ->
    Result;
with_output(Result, Output) ->
    Limit = 500,
    Capped = case unicode:characters_to_list(Output) of
        Text when length(Text) > Limit ->
            Notice = "\nOutput was truncated. Please limit to 500 chars",
            [lists:sublist(Text, Limit - length(Notice)), Notice];
        Text ->
            Text
    end,
    Result#{output => unicode:characters_to_binary(Capped)}.

write_report(Report, Directory) ->
    Json = json:format(Report, #{indent => 2}),
    ok = file:write_file(os:getenv("EXERCISM_RESULTS"), redact_directory(Json, Directory)).

redact_directory(Text, Directory) ->
    binary:replace(unicode:characters_to_binary(Text), Directory, <<"<solution-dir>">>, [global]).

format_term(Reason) ->
    format_message("~tp", [Reason]).

format_message(Format, Args) ->
    unicode:characters_to_binary(io_lib:format(Format, Args)).
