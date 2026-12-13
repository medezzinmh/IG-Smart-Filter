prompt --application/set_environment
set define off verify off feedback off
whenever sqlerror exit sql.sqlcode rollback
--------------------------------------------------------------------------------
--
-- Oracle APEX export file
--
-- You should run this script using a SQL client connected to the database as
-- the owner (parsing schema) of the application or as a database user with the
-- APEX_ADMINISTRATOR_ROLE role.
--
-- This export file has been automatically generated. Modifying this file is not
-- supported by Oracle and can lead to unexpected application and/or instance
-- behavior now or in the future.
--
-- NOTE: Calls to apex_application_install override the defaults below.
--
--------------------------------------------------------------------------------
begin
wwv_flow_imp.import_begin (
 p_version_yyyy_mm_dd=>'2026.04.07'
,p_release=>'26.2.0'
,p_default_workspace_id=>2400489610599398
,p_default_application_id=>4000000
,p_default_id_offset=>0
,p_default_owner=>'DEMO_APX'
);
end;
/
 
prompt APPLICATION 4000000 - MEM on APEX
--
-- Application Export:
--   Application:     4000000
--   Name:            MEM on APEX
--   Date and Time:   02:56 Dimanche Décembre 13, 2026
--   Exported By:     DEMO_APX
--   Flashback:       0
--   Export Type:     Component Export
--   Manifest
--     PLUGIN: 5072674005093
--   Manifest End
--   Version:         26.2.0
--   Instance ID:     1387862875511526
--

begin
  -- replace components
  wwv_flow_imp.g_mode := 'REPLACE';
end;
/
prompt --application/shared_components/plugins/dynamic_action/ig_smartfilter
begin
wwv_flow_imp_shared.create_plugin(
 p_id=>wwv_flow_imp.id(5072674005093)
,p_plugin_type=>'DYNAMIC ACTION'
,p_name=>'IG.SMARTFILTER'
,p_display_name=>'IG Smart Filter'
,p_apexlang_name=>'igSmartFilter'
,p_category=>'AI'
,p_javascript_file_urls=>'#PLUGIN_FILES#ig-smartfilter/js/ig-smartfilter.js'
,p_css_file_urls=>'#PLUGIN_FILES#ig-smartfilter/css/ig-smartfilter.css'
,p_plsql_code=>wwv_flow_string.join(wwv_flow_t_varchar2(
'------------------------------------------------------------------------------',
'-- IG Smart Filter',
'-- Turns a natural-language question into native Interactive Grid filters.',
'-- The AI never writes SQL: it returns a filter list that is validated here',
'-- (known columns, allow-listed operators, typed values) and then applied in',
'-- the browser through the standard Interactive Grid filter API.',
'------------------------------------------------------------------------------',
'',
'function igsf_operators ( p_data_type in varchar2 ) return varchar2',
'is',
'begin',
'    return case p_data_type',
'               when ''NUMBER'' then '':EQ:NEQ:LT:LTE:GT:GTE:BETWEEN:IN:NIN:N:NN:''',
'               when ''DATE''   then '':EQ:NEQ:LT:LTE:GT:GTE:BETWEEN:LAST:NEXT:N:NN:''',
'               else               '':EQ:NEQ:C:NC:S:IN:NIN:N:NN:''',
'           end;',
'end igsf_operators;',
'',
'function igsf_date ( p_value in varchar2 ) return varchar2',
'is',
'begin',
'    -- IG stores date filter values in the canonical YYYYMMDDHH24MISS format',
'    return to_char( to_date( substr( trim( p_value ), 1, 10 ), ''YYYY-MM-DD'' ), ''YYYYMMDD'' ) || ''000000'';',
'end igsf_date;',
'',
'function igsf_number ( p_value in varchar2 ) return varchar2',
'is',
'    l_num number;',
'begin',
'    l_num := to_number( replace( trim( p_value ), '','', ''.'' ),',
'                        ''999999999999999999D9999999999'',',
'                        ''NLS_NUMERIC_CHARACTERS=''''.,'''''' );',
'    -- session decimal separator, as expected by the Interactive Grid',
'    return to_char( l_num );',
'end igsf_number;',
'',
'function igsf_value ( p_value in varchar2, p_data_type in varchar2 ) return varchar2',
'is',
'begin',
'    return case p_data_type',
'               when ''DATE''   then igsf_date( p_value )',
'               when ''NUMBER'' then igsf_number( p_value )',
'               else substr( p_value, 1, 200 )',
'           end;',
'end igsf_value;',
'',
'procedure igsf_render (',
'    p_plugin         in            apex_plugin.t_plugin,',
'    p_dynamic_action in            apex_plugin.t_dynamic_action,',
'    p_param          in            apex_plugin.t_dynamic_action_render_param,',
'    p_result         in out nocopy apex_plugin.t_dynamic_action_render_result )',
'is',
'    l_language varchar2(10) := case when lower( trim( p_dynamic_action.attributes.get_varchar2( ''language'' ) ) ) in ( ''en'', ''fr'' ) then lower( trim( p_dynamic_action.attributes.get_varchar2( ''language'' ) ) ) when lower( substr( apex_application.g_bro'
||'wser_language, 1, 2 ) ) = ''fr'' then ''fr'' else ''en'' end;',
'begin',
'    p_result.function_name   := ''igSmartFilterInit'';',
'    p_result.ajax_identifier := apex_plugin.get_ajax_identifier;',
'',
'    p_result.function_param.open_object;',
'    p_result.function_param.put( ''ajaxIdentifier'', p_result.ajax_identifier );',
'    p_result.function_param.put( ''language'',       case when l_language = ''fr'' then ''fr'' else ''en'' end );',
'    p_result.function_param.put( ''placeholder'',    p_dynamic_action.attributes.get_varchar2( ''placeholder'' ) );',
'    p_result.function_param.put( ''examples'',       p_dynamic_action.attributes.get_varchar2( ''examples'' ) );',
'    p_result.function_param.close_object;',
'end igsf_render;',
'',
'procedure igsf_ajax (',
'    p_plugin         in            apex_plugin.t_plugin,',
'    p_dynamic_action in            apex_plugin.t_dynamic_action,',
'    p_param          in            apex_plugin.t_dynamic_action_ajax_param,',
'    p_result         in out nocopy apex_plugin.t_dynamic_action_ajax_result )',
'is',
'    c_max_question constant pls_integer := 500;',
'',
'    l_service     varchar2(255) := trim( p_dynamic_action.attributes.get_varchar2( ''ai-service'' ) );',
'    l_max_filters pls_integer   := nvl( to_number( p_dynamic_action.attributes.get_varchar2( ''max-filters'' ) ), 5 );',
'    l_language    varchar2(10)  := case when lower( trim( p_dynamic_action.attributes.get_varchar2( ''language'' ) ) ) in ( ''en'', ''fr'' ) then lower( trim( p_dynamic_action.attributes.get_varchar2( ''language'' ) ) ) when lower( substr( apex_application.g'
||'_browser_language, 1, 2 ) ) = ''fr'' then ''fr'' else ''en'' end;',
'    l_question    varchar2(32767) := substr( trim( apex_application.g_x01 ), 1, c_max_question );',
'    l_columns     clob := apex_application.g_clob_01;',
'',
'    l_cols_json   json_array_t;',
'    l_col         json_object_t;',
'    l_types       apex_t_varchar2 := apex_t_varchar2();',
'    l_names       apex_t_varchar2 := apex_t_varchar2();',
'    l_labels      apex_t_varchar2 := apex_t_varchar2();',
'    l_catalog     clob;',
'',
'    l_system      clob;',
'    l_schema      clob;',
'    l_answer      clob;',
'    l_resp        json_object_t;',
'    l_filters     json_array_t;',
'    l_f           json_object_t;',
'    l_vals        json_array_t;',
'',
'    l_idx         pls_integer;',
'    l_name        varchar2(128);',
'    l_type        varchar2(30);',
'    l_op          varchar2(30);',
'    l_value       varchar2(4000);',
'    l_label       varchar2(4000);',
'    l_count       pls_integer := 0;',
'',
'    function find_col ( p_name in varchar2 ) return pls_integer is',
'    begin',
'        for i in 1 .. l_names.count loop',
'            if l_names(i) = upper( p_name ) then',
'                return i;',
'            end if;',
'        end loop;',
'        return null;',
'    end find_col;',
'',
'    procedure error_out ( p_message in varchar2 ) is',
'    begin',
'        apex_json.open_object;',
'        apex_json.write( ''success'', false );',
'        apex_json.write( ''message'', p_message );',
'        apex_json.close_object;',
'    end error_out;',
'begin',
'    if l_question is null then',
'        error_out( case when l_language = ''fr'' then ''Saisissez une question.'' else ''Please enter a question.'' end );',
'        return;',
'    end if;',
'',
'    -- 1. Column catalog sent by the browser (only used to describe the grid to the AI',
'    --    and to validate its answer; filters are re-validated by the IG on the server).',
'    l_cols_json := json_array_t.parse( l_columns );',
'    for i in 0 .. least( l_cols_json.get_size - 1, 59 ) loop',
'        l_col := treat( l_cols_json.get(i) as json_object_t );',
'        l_names.extend;  l_names( l_names.count )  := upper( substr( l_col.get_string( ''name'' ), 1, 128 ) );',
'        l_labels.extend; l_labels( l_labels.count ) := substr( l_col.get_string( ''label'' ), 1, 255 );',
'        l_types.extend;  l_types( l_types.count )  :=',
'            case upper( l_col.get_string( ''type'' ) )',
'                when ''NUMBER'' then ''NUMBER''',
'                when ''DATE'' then ''DATE''',
'                when ''TIMESTAMP'' then ''DATE''',
'                when ''TIMESTAMP_TZ'' then ''DATE''',
'                when ''TIMESTAMP_LTZ'' then ''DATE''',
'                else ''VARCHAR2''',
'            end;',
'    end loop;',
'    l_catalog := l_cols_json.to_clob;',
'',
'    -- 2. Ask the AI for a structured filter list',
'    l_system :=',
'        ''You convert a user request into filters for an Oracle APEX Interactive Grid.'' || chr(10) ||',
'        ''Today is '' || to_char( sysdate, ''YYYY-MM-DD (Day)'', ''NLS_DATE_LANGUAGE=ENGLISH'' ) || ''.'' || chr(10) ||',
'        ''Columns (name, label, type, optional sample values): '' || l_catalog || chr(10) ||',
'        ''Rules:'' || chr(10) ||',
'        ''- Use only the column names listed above. Never write SQL.'' || chr(10) ||',
'        ''- Operators: EQ, NEQ, LT, LTE, GT, GTE, BETWEEN (value and value2), IN and NIN (values array), '' ||',
'        ''C contains, NC does not contain, S starts with, N is empty, NN is not empty, '' ||',
'        ''LAST and NEXT for relative dates (value = number, unit = D, W, M or Y).'' || chr(10) ||',
'        ''- Text columns: when sample values exist, use the exact sample spelling with EQ or IN; otherwise use C.'' || chr(10) ||',
'        ''- Dates: YYYY-MM-DD. Numbers: plain digits with a dot as decimal separator.'' || chr(10) ||',
'        ''- Words such as overdue or late mean a due date before today.'' || chr(10) ||',
'        ''- At most '' || l_max_filters || '' filters. If nothing matches a column, put free text in "search".'' || chr(10) ||',
'        ''- "summary": one short sentence describing the filters, written in '' ||',
'        case when l_language = ''fr'' then ''French'' else ''the language of the user request'' end || ''.'';',
'',
'    l_schema := ''{"type":"object","properties":{'' ||',
'        ''"filters":{"type":"array","items":{"type":"object","properties":{'' ||',
'            ''"column":{"type":"string"},'' ||',
'            ''"operator":{"type":"string","enum":["EQ","NEQ","LT","LTE","GT","GTE","BETWEEN","IN","NIN","C","NC","S","N","NN","LAST","NEXT"]},'' ||',
'            ''"value":{"type":"string"},"value2":{"type":"string"},'' ||',
'            ''"values":{"type":"array","items":{"type":"string"}},'' ||',
'            ''"unit":{"type":"string","enum":["D","W","M","Y"]}},'' ||',
'        ''"required":["column","operator"]}},'' ||',
'        ''"search":{"type":"string"},"summary":{"type":"string"}},'' ||',
'        ''"required":["filters","summary"]}'';',
'',
'    -- One call; the expected JSON shape is described in the system prompt.',
'    -- (Provider-side schema validation is not used: some models wrap or extend',
'    -- the JSON, and every filter is strictly validated below anyway.)',
'    l_answer := apex_ai.generate(',
'                    p_prompt            => l_question,',
'                    p_system_prompt     => l_system || chr(10) ||',
'                        ''Answer with a single JSON object only, no markdown, matching this JSON schema: '' || l_schema,',
'                    p_service_static_id => l_service );',
'',
'    -- Keep only the JSON object (drops markdown fences or surrounding text)',
'    if instr( l_answer, ''{'' ) > 0 then',
'        l_answer := substr( l_answer,',
'                            instr( l_answer, ''{'' ),',
'                            instr( l_answer, ''}'', -1 ) - instr( l_answer, ''{'' ) + 1 );',
'    end if;',
'    l_resp    := json_object_t.parse( l_answer );',
'    l_filters := nvl( l_resp.get_array( ''filters'' ), json_array_t() );',
'',
'    -- 3. Validate and normalize every filter before sending it back',
'    apex_json.open_object;',
'    apex_json.write( ''success'', true );',
'    apex_json.write( ''summary'', substr( l_resp.get_string( ''summary'' ), 1, 500 ) );',
'    apex_json.write( ''search'',  substr( l_resp.get_string( ''search'' ), 1, 200 ) );',
'    apex_json.open_array( ''filters'' );',
'',
'    for i in 0 .. l_filters.get_size - 1 loop',
'        exit when l_count >= l_max_filters;',
'        begin',
'            l_f    := treat( l_filters.get(i) as json_object_t );',
'            l_idx  := find_col( l_f.get_string( ''column'' ) );',
'            l_op   := upper( l_f.get_string( ''operator'' ) );',
'            continue when l_idx is null;',
'',
'            l_name := l_names( l_idx );',
'            l_type := l_types( l_idx );',
'            continue when instr( igsf_operators( l_type ), '':'' || l_op || '':'' ) = 0;',
'',
'            l_value := null;',
'            l_label := l_labels( l_idx );',
'',
'            if l_op in ( ''N'', ''NN'' ) then',
'                l_value := null;',
'            elsif l_op = ''BETWEEN'' then',
'                l_value := igsf_value( l_f.get_string( ''value'' ),  l_type ) || ''~'' ||',
'                           igsf_value( l_f.get_string( ''value2'' ), l_type );',
'            elsif l_op in ( ''LAST'', ''NEXT'' ) then',
'                l_value := to_char( greatest( 1, least( 999, trunc( to_number( l_f.get_string( ''value'' ) ) ) ) ) )',
'                           || ''~'' || case when l_f.get_string( ''unit'' ) in ( ''D'', ''W'', ''M'', ''Y'' )',
'                                          then l_f.get_string( ''unit'' ) else ''D'' end;',
'            elsif l_op in ( ''IN'', ''NIN'' ) then',
'                l_vals := l_f.get_array( ''values'' );',
'                if l_vals is null or l_vals.get_size = 0 then',
'                    l_value := igsf_value( l_f.get_string( ''value'' ), l_type );',
'                else',
'                    for j in 0 .. least( l_vals.get_size - 1, 19 ) loop',
'                        l_value := l_value || case when j > 0 then chr(1) end',
'                                   || igsf_value( l_vals.get_string(j), l_type );',
'                    end loop;',
'                end if;',
'            else',
'                l_value := igsf_value( l_f.get_string( ''value'' ), l_type );',
'            end if;',
'',
'            continue when l_op not in ( ''N'', ''NN'' ) and l_value is null;',
'',
'            apex_json.open_object;',
'            apex_json.write( ''columnName'', l_name );',
'            apex_json.write( ''label'',      l_label );',
'            apex_json.write( ''operator'',   l_op );',
'            apex_json.write( ''value'',      l_value );',
'            apex_json.write( ''dataType'',   l_type );',
'            apex_json.close_object;',
'            l_count := l_count + 1;',
'        exception',
'            when others then',
'                apex_debug.warn( ''IG Smart Filter - filter %s ignored: %s'', i, sqlerrm );',
'        end;',
'    end loop;',
'',
'    apex_json.close_array;',
'    apex_json.close_object;',
'exception',
'    when others then',
'        apex_debug.error( ''IG Smart Filter - %s'', sqlerrm );',
'        error_out( case when l_language = ''fr''',
unistr('                        then ''Impossible d''''interpr\00E9ter la demande. Reformulez ou v\00E9rifiez le service IA.'''),
'                        else ''The request could not be interpreted. Rephrase it or check the AI service.'' end );',
'end igsf_ajax;'))
,p_api_version=>3
,p_render_function=>'igsf_render'
,p_ajax_function=>'igsf_ajax'
,p_standard_attributes=>'REGION:REQUIRED'
,p_help_text=>'Adds a natural-language search bar above an Interactive Grid. The request is sent to an APEX Generative AI service, which returns a list of filters. The plug-in validates the columns, operators and values on the server, then applies them as native In'
||'teractive Grid filters. The AI never generates SQL.'
,p_version_identifier=>'1.0'
,p_about_url=>'https://github.com/medezzinmh'
,p_plugin_comment=>wwv_flow_string.join(wwv_flow_t_varchar2(
'Natural-language filtering for Interactive Grids using APEX Generative AI services.',
'Version: 1.0',
'Author: Mohamed Ezzin Mahmoudi'))
,p_files_version=>2461388024118
);
wwv_flow_imp_shared.create_plugin_attribute(
 p_id=>wwv_flow_imp.id(5180567005094)
,p_plugin_id=>wwv_flow_imp.id(5072674005093)
,p_attribute_scope=>'COMPONENT'
,p_attribute_sequence=>1
,p_display_sequence=>10
,p_static_id=>'ai-service'
,p_prompt=>'AI Service Static ID'
,p_apexlang_name=>'aiService'
,p_attribute_type=>'TEXT'
,p_is_required=>false
,p_is_translatable=>false
,p_help_text=>'Static ID of the Generative AI service defined in Workspace Utilities > Generative AI. Leave empty to use the application''s default AI service.'
);
wwv_flow_imp_shared.create_plugin_attribute(
 p_id=>wwv_flow_imp.id(5802186005094)
,p_plugin_id=>wwv_flow_imp.id(5072674005093)
,p_attribute_scope=>'COMPONENT'
,p_attribute_sequence=>4
,p_display_sequence=>40
,p_static_id=>'examples'
,p_prompt=>'Example Requests'
,p_apexlang_name=>'examples'
,p_attribute_type=>'TEXTAREA'
,p_is_required=>false
,p_is_translatable=>true
,p_help_text=>'Optional example requests, one per line. They are displayed as clickable suggestions under the search bar.'
);
wwv_flow_imp_shared.create_plugin_attribute(
 p_id=>wwv_flow_imp.id(5237149005094)
,p_plugin_id=>wwv_flow_imp.id(5072674005093)
,p_attribute_scope=>'COMPONENT'
,p_attribute_sequence=>2
,p_display_sequence=>20
,p_static_id=>'language'
,p_prompt=>'Language'
,p_apexlang_name=>'language'
,p_attribute_type=>'SELECT LIST'
,p_is_required=>true
,p_default_value=>'auto'
,p_is_translatable=>false
,p_lov_type=>'STATIC'
,p_help_text=>'Language of the search bar and messages. Automatic follows the current application language. Users can still type their request in any language.'
);
wwv_flow_imp_shared.create_plugin_attr_value(
 p_id=>wwv_flow_imp.id(5339762005094)
,p_plugin_attribute_id=>wwv_flow_imp.id(5237149005094)
,p_display_sequence=>5
,p_display_value=>'Automatic (application language)'
,p_return_value=>'auto'
,p_apexlang_name=>'auto'
,p_is_quick_pick=>true
);
wwv_flow_imp_shared.create_plugin_attr_value(
 p_id=>wwv_flow_imp.id(5475108005094)
,p_plugin_attribute_id=>wwv_flow_imp.id(5237149005094)
,p_display_sequence=>10
,p_display_value=>'English'
,p_return_value=>'en'
,p_apexlang_name=>'english'
,p_is_quick_pick=>true
);
wwv_flow_imp_shared.create_plugin_attr_value(
 p_id=>wwv_flow_imp.id(5594965005094)
,p_plugin_attribute_id=>wwv_flow_imp.id(5237149005094)
,p_display_sequence=>20
,p_display_value=>unistr('Fran\00E7ais')
,p_return_value=>'fr'
,p_apexlang_name=>'francais'
,p_is_quick_pick=>true
);
wwv_flow_imp_shared.create_plugin_attribute(
 p_id=>wwv_flow_imp.id(5885232005094)
,p_plugin_id=>wwv_flow_imp.id(5072674005093)
,p_attribute_scope=>'COMPONENT'
,p_attribute_sequence=>5
,p_display_sequence=>50
,p_static_id=>'max-filters'
,p_prompt=>'Maximum Filters'
,p_apexlang_name=>'maxFilters'
,p_attribute_type=>'INTEGER'
,p_is_required=>true
,p_default_value=>'5'
,p_is_translatable=>false
,p_help_text=>'Maximum number of filters applied for one request.'
);
wwv_flow_imp_shared.create_plugin_attribute(
 p_id=>wwv_flow_imp.id(5687091005094)
,p_plugin_id=>wwv_flow_imp.id(5072674005093)
,p_attribute_scope=>'COMPONENT'
,p_attribute_sequence=>3
,p_display_sequence=>30
,p_static_id=>'placeholder'
,p_prompt=>'Placeholder'
,p_apexlang_name=>'placeholder'
,p_attribute_type=>'TEXT'
,p_is_required=>false
,p_is_translatable=>true
,p_help_text=>'Text displayed in the empty search bar. Leave empty to use the default text for the selected language.'
);
end;
/
begin
wwv_flow_imp.g_varchar2_table := wwv_flow_imp.empty_varchar2_table;
wwv_flow_imp.g_varchar2_table(1) := '2F2A20494720536D6172742046696C74657220312E30202A2F0A2E69677366207B0A20202D2D696773662D616363656E743A20766172282D2D75742D70616C657474652D7072696D6172792C2023326536636235293B0A20202D2D696773662D73757266';
wwv_flow_imp.g_varchar2_table(2) := '6163653A20766172282D2D75742D636F6D706F6E656E742D6261636B67726F756E642D636F6C6F722C2023666666293B0A20202D2D696773662D626F726465723A20766172282D2D75742D636F6D706F6E656E742D626F726465722D636F6C6F722C2072';
wwv_flow_imp.g_varchar2_table(3) := '6762612831352C2032332C2034322C202E313429293B0A20202D2D696773662D6D757465643A20766172282D2D75742D636F6D706F6E656E742D746578742D6D757465642D636F6C6F722C2023356636623761293B0A20206D617267696E2D626F74746F';
wwv_flow_imp.g_varchar2_table(4) := '6D3A202E373572656D3B0A7D0A0A2F2A2053656172636820626172202A2F0A2E696773662D626172207B0A2020706F736974696F6E3A2072656C61746976653B0A2020646973706C61793A20666C65783B0A2020616C69676E2D6974656D733A2063656E';
wwv_flow_imp.g_varchar2_table(5) := '7465723B0A20206761703A202E3572656D3B0A202070616464696E673A202E33373572656D202E33373572656D202E33373572656D202E38373572656D3B0A20206261636B67726F756E643A20766172282D2D696773662D73757266616365293B0A2020';
wwv_flow_imp.g_varchar2_table(6) := '626F726465723A2031707820736F6C696420766172282D2D696773662D626F72646572293B0A2020626F726465722D7261646975733A20313270783B0A2020626F782D736861646F773A2030203170782032707820726762612831352C2032332C203432';
wwv_flow_imp.g_varchar2_table(7) := '2C202E3035293B0A20207472616E736974696F6E3A20626F726465722D636F6C6F72202E31357320656173652C20626F782D736861646F77202E31357320656173653B0A7D0A2E696773662D6261723A666F6375732D77697468696E207B0A2020626F72';
wwv_flow_imp.g_varchar2_table(8) := '6465722D636F6C6F723A20766172282D2D696773662D616363656E74293B0A2020626F782D736861646F773A2030203020302033707820636F6C6F722D6D697828696E20737267622C20766172282D2D696773662D616363656E7429203138252C207472';
wwv_flow_imp.g_varchar2_table(9) := '616E73706172656E74293B0A7D0A2E696773662D737061726B207B0A2020666C65783A206E6F6E653B0A2020666F6E742D73697A653A20313670783B0A2020636F6C6F723A20766172282D2D696773662D616363656E74293B0A7D0A2E696773662D696E';
wwv_flow_imp.g_varchar2_table(10) := '707574207B0A2020666C65783A20312031206175746F3B0A20206D696E2D77696474683A20303B0A202070616464696E673A202E3572656D20303B0A2020666F6E743A20696E68657269743B0A2020666F6E742D73697A653A202E3933373572656D3B0A';
wwv_flow_imp.g_varchar2_table(11) := '2020636F6C6F723A20696E68657269743B0A20206261636B67726F756E643A207472616E73706172656E743B0A2020626F726465723A20303B0A20206F75746C696E653A20303B0A7D0A2E696773662D696E7075743A3A706C616365686F6C646572207B';
wwv_flow_imp.g_varchar2_table(12) := '20636F6C6F723A20766172282D2D696773662D6D75746564293B207D0A2E696773662D636C656172207B0A2020666C65783A206E6F6E653B0A2020646973706C61793A20677269643B0A2020706C6163652D6974656D733A2063656E7465723B0A202077';
wwv_flow_imp.g_varchar2_table(13) := '696474683A20323870783B0A20206865696768743A20323870783B0A202070616464696E673A20303B0A2020636F6C6F723A20766172282D2D696773662D6D75746564293B0A20206261636B67726F756E643A207472616E73706172656E743B0A202062';
wwv_flow_imp.g_varchar2_table(14) := '6F726465723A20303B0A2020626F726465722D7261646975733A203530253B0A2020637572736F723A20706F696E7465723B0A7D0A2E696773662D636C6561723A686F766572207B206261636B67726F756E643A20636F6C6F722D6D697828696E207372';
wwv_flow_imp.g_varchar2_table(15) := '67622C2063757272656E74436F6C6F72203130252C207472616E73706172656E74293B207D0A2E696773662D7375626D6974207B20666C65783A206E6F6E653B20626F726465722D7261646975733A203970783B207D0A0A2F2A20427573792073746174';
wwv_flow_imp.g_varchar2_table(16) := '653A20616E696D61746564206772616469656E7420626F72646572202A2F0A2E696773662E69732D62757379202E696773662D626172207B0A2020626F726465722D636F6C6F723A207472616E73706172656E743B0A20206261636B67726F756E643A0A';
wwv_flow_imp.g_varchar2_table(17) := '202020206C696E6561722D6772616469656E7428766172282D2D696773662D73757266616365292C20766172282D2D696773662D7375726661636529292070616464696E672D626F782C0A202020206C696E6561722D6772616469656E74283930646567';
wwv_flow_imp.g_varchar2_table(18) := '2C20766172282D2D696773662D616363656E74292C20236138353566372C20236563343839392C20766172282D2D696773662D616363656E74292920626F726465722D626F783B0A20206261636B67726F756E642D73697A653A20313030252031303025';
wwv_flow_imp.g_varchar2_table(19) := '2C203330302520313030253B0A2020616E696D6174696F6E3A20696773662D666C6F77203273206C696E65617220696E66696E6974653B0A7D0A2E696773662E69732D62757379202E696773662D7375626D6974207B206F7061636974793A202E363B20';
wwv_flow_imp.g_varchar2_table(20) := '706F696E7465722D6576656E74733A206E6F6E653B207D0A406B65796672616D657320696773662D666C6F77207B20746F207B206261636B67726F756E642D706F736974696F6E3A203020302C203330302520303B207D207D0A0A2F2A204578616D706C';
wwv_flow_imp.g_varchar2_table(21) := '65206368697073202A2F0A2E696773662D6578616D706C6573207B0A2020646973706C61793A20666C65783B0A2020666C65782D777261703A20777261703B0A2020616C69676E2D6974656D733A2063656E7465723B0A20206761703A202E3337357265';
wwv_flow_imp.g_varchar2_table(22) := '6D3B0A20206D617267696E2D746F703A202E3572656D3B0A7D0A2E696773662D6578616D706C65732D6C6162656C207B20666F6E742D73697A653A202E373572656D3B20636F6C6F723A20766172282D2D696773662D6D75746564293B206D617267696E';
wwv_flow_imp.g_varchar2_table(23) := '2D72696768743A202E31323572656D3B207D0A2E696773662D63686970207B0A202070616464696E673A202E323572656D202E36323572656D3B0A2020666F6E743A20696E68657269743B0A2020666F6E742D73697A653A202E373572656D3B0A202063';
wwv_flow_imp.g_varchar2_table(24) := '6F6C6F723A20696E68657269743B0A20206261636B67726F756E643A20766172282D2D696773662D73757266616365293B0A2020626F726465723A2031707820736F6C696420766172282D2D696773662D626F72646572293B0A2020626F726465722D72';
wwv_flow_imp.g_varchar2_table(25) := '61646975733A2039393970783B0A2020637572736F723A20706F696E7465723B0A20207472616E736974696F6E3A20626F726465722D636F6C6F72202E31357320656173652C20636F6C6F72202E31357320656173653B0A7D0A2E696773662D63686970';
wwv_flow_imp.g_varchar2_table(26) := '3A686F7665722C0A2E696773662D636869703A666F6375732D76697369626C65207B0A2020636F6C6F723A20766172282D2D696773662D616363656E74293B0A2020626F726465722D636F6C6F723A20766172282D2D696773662D616363656E74293B0A';
wwv_flow_imp.g_varchar2_table(27) := '7D0A0A2F2A20537461747573202F20726573756C74202A2F0A2E696773662D7374617475733A656D707479207B20646973706C61793A206E6F6E653B207D0A2E696773662D737461747573207B0A20206D617267696E2D746F703A202E3572656D3B0A20';
wwv_flow_imp.g_varchar2_table(28) := '2070616464696E673A202E3572656D202E373572656D3B0A2020666F6E742D73697A653A202E3831323572656D3B0A20206C696E652D6865696768743A20312E353B0A2020626F726465722D7261646975733A203870783B0A7D0A2E696773662D737461';
wwv_flow_imp.g_varchar2_table(29) := '7475735B646174612D6B696E643D22696E666F225D207B20636F6C6F723A20766172282D2D696773662D6D75746564293B207D0A2E696773662D7374617475735B646174612D6B696E643D227761726E696E67225D207B206261636B67726F756E643A20';
wwv_flow_imp.g_varchar2_table(30) := '636F6C6F722D6D697828696E20737267622C20236439373730362039252C207472616E73706172656E74293B207D0A2E696773662D7374617475735B646174612D6B696E643D226572726F72225D207B206261636B67726F756E643A20636F6C6F722D6D';
wwv_flow_imp.g_varchar2_table(31) := '697828696E20737267622C20236463323632362039252C207472616E73706172656E74293B207D0A2E696773662D7374617475735B646174612D6B696E643D2273756363657373225D207B206261636B67726F756E643A20636F6C6F722D6D697828696E';
wwv_flow_imp.g_varchar2_table(32) := '20737267622C20766172282D2D696773662D616363656E74292037252C207472616E73706172656E74293B207D0A0A2E696773662D726573756C74207B20646973706C61793A20666C65783B20666C65782D777261703A20777261703B20616C69676E2D';
wwv_flow_imp.g_varchar2_table(33) := '6974656D733A2063656E7465723B206761703A202E3572656D202E373572656D3B207D0A2E696773662D726573756C742D7469746C65207B20646973706C61793A20696E6C696E652D666C65783B20616C69676E2D6974656D733A2063656E7465723B20';
wwv_flow_imp.g_varchar2_table(34) := '6761703A202E33373572656D3B20666F6E742D7765696768743A203630303B207D0A2E696773662D726573756C742D7469746C65202E6661207B20636F6C6F723A20233136613334613B207D0A2E696773662D66696C74657273207B20646973706C6179';
wwv_flow_imp.g_varchar2_table(35) := '3A20666C65783B20666C65782D777261703A20777261703B206761703A202E33373572656D3B206D617267696E3A20303B2070616464696E673A20303B206C6973742D7374796C653A206E6F6E653B207D0A2E696773662D66696C746572207B0A202070';
wwv_flow_imp.g_varchar2_table(36) := '616464696E673A202E31323572656D202E3572656D3B0A2020666F6E742D73697A653A202E373572656D3B0A20206261636B67726F756E643A20766172282D2D696773662D73757266616365293B0A2020626F726465723A2031707820736F6C69642076';
wwv_flow_imp.g_varchar2_table(37) := '6172282D2D696773662D626F72646572293B0A2020626F726465722D7261646975733A203670783B0A7D0A2E696773662D66696C746572207370616E207B20636F6C6F723A20766172282D2D696773662D616363656E74293B20666F6E742D7765696768';
wwv_flow_imp.g_varchar2_table(38) := '743A203630303B207D0A2E696773662D7265736574207B0A20206D617267696E2D6C6566743A206175746F3B0A202070616464696E673A20303B0A2020666F6E743A20696E68657269743B0A2020666F6E742D73697A653A202E373572656D3B0A202063';
wwv_flow_imp.g_varchar2_table(39) := '6F6C6F723A20766172282D2D696773662D616363656E74293B0A20206261636B67726F756E643A206E6F6E653B0A2020626F726465723A20303B0A2020746578742D6465636F726174696F6E3A20756E6465726C696E653B0A2020637572736F723A2070';
wwv_flow_imp.g_varchar2_table(40) := '6F696E7465723B0A7D0A0A2F2A205468696E6B696E6720646F7473202A2F0A2E696773662D646F7473207B20646973706C61793A20696E6C696E652D666C65783B206761703A203370783B206D617267696E2D72696768743A202E3572656D3B20766572';
wwv_flow_imp.g_varchar2_table(41) := '746963616C2D616C69676E3A206D6964646C653B207D0A2E696773662D646F74732069207B0A202077696474683A203570783B0A20206865696768743A203570783B0A2020626F726465722D7261646975733A203530253B0A20206261636B67726F756E';
wwv_flow_imp.g_varchar2_table(42) := '643A20766172282D2D696773662D616363656E74293B0A2020616E696D6174696F6E3A20696773662D626F756E636520317320696E66696E69746520656173652D696E2D6F75743B0A7D0A2E696773662D646F747320693A6E74682D6368696C64283229';
wwv_flow_imp.g_varchar2_table(43) := '207B20616E696D6174696F6E2D64656C61793A202E3135733B207D0A2E696773662D646F747320693A6E74682D6368696C64283329207B20616E696D6174696F6E2D64656C61793A202E33733B207D0A406B65796672616D657320696773662D626F756E';
wwv_flow_imp.g_varchar2_table(44) := '6365207B2030252C203830252C2031303025207B206F7061636974793A202E333B207472616E73666F726D3A207472616E736C617465592830293B207D20343025207B206F7061636974793A20313B207472616E73666F726D3A207472616E736C617465';
wwv_flow_imp.g_varchar2_table(45) := '59282D337078293B207D207D0A0A406D6564696120286D61782D77696474683A20363430707829207B0A20202E696773662D7375626D6974202E742D427574746F6E2D6C6162656C207B20666F6E742D73697A653A202E3831323572656D3B207D0A2020';
wwv_flow_imp.g_varchar2_table(46) := '2E696773662D7265736574207B206D617267696E2D6C6566743A20303B207D0A7D0A406D656469612028707265666572732D726564756365642D6D6F74696F6E3A2072656475636529207B0A20202E696773662E69732D62757379202E696773662D6261';
wwv_flow_imp.g_varchar2_table(47) := '722C202E696773662D646F74732069207B20616E696D6174696F6E3A206E6F6E653B207D0A7D0A';
null;
end;
/
begin
wwv_flow_imp_shared.create_plugin_file(
 p_id=>wwv_flow_imp.id(5914103005095)
,p_plugin_id=>wwv_flow_imp.id(5072674005093)
,p_file_name=>'ig-smartfilter/css/ig-smartfilter.css'
,p_mime_type=>'text/css'
,p_file_charset=>'utf-8'
,p_file_content=>wwv_flow_imp.varchar2_to_blob(wwv_flow_imp.g_varchar2_table)
);
end;
/
begin
wwv_flow_imp.g_varchar2_table := wwv_flow_imp.empty_varchar2_table;
wwv_flow_imp.g_varchar2_table(1) := '2F2A210A202A20494720536D6172742046696C74657220312E30202D206E61747572616C2D6C616E67756167652066696C7465727320666F72204F7261636C65204150455820496E7465726163746976652047726964730A202A20417574686F723A204D';
wwv_flow_imp.g_varchar2_table(2) := '6F68616D656420457A7A696E204D61686D6F756469202D204D4954204C6963656E73650A202A0A202A205468652041492072657475726E7320612076616C696461746564206C697374206F662066696C7465727320286E657665722053514C292E205468';
wwv_flow_imp.g_varchar2_table(3) := '657920617265206170706C6965642077697468207468650A202A206E617469766520496E74657261637469766520477269642066696C746572204150492C20736F2075736572732063616E2072657669657720616E642065646974207468656D20617320';
wwv_flow_imp.g_varchar2_table(4) := '757375616C2E0A202A2F0A2866756E6374696F6E2028617065782C202429207B0A20202275736520737472696374223B0A0A2020636F6E7374204D41585F48494E5453203D2031323B2020202020202F2F206D61782064697374696E63742073616D706C';
wwv_flow_imp.g_varchar2_table(5) := '652076616C7565732073656E7420706572207465787420636F6C756D6E0A2020636F6E7374204D41585F48494E545F4C454E475448203D2034303B0A0A2020636F6E73742054455854203D207B0A20202020656E3A207B0A202020202020706C61636568';
wwv_flow_imp.g_varchar2_table(6) := '6F6C6465723A20224465736372696265207768617420796F7520617265206C6F6F6B696E6720666F722C20652E672E2068696768207072696F72697479207461736B7320696E204954206E6F7420636F6D706C65746564222C0A2020202020206C616265';
wwv_flow_imp.g_varchar2_table(7) := '6C3A202246696C746572207468652067726964207769746820612073656E74656E6365222C0A2020202020207375626D69743A202246696C746572222C0A202020202020636C6561723A2022436C656172222C0A2020202020207468696E6B696E673A20';
wwv_flow_imp.g_varchar2_table(8) := '22496E74657270726574696E6720796F75722072657175657374E280A6222C0A2020202020206170706C6965643A202246696C74657273206170706C696564222C0A2020202020206E6F6E653A20224E6F206D61746368696E672066696C746572207761';
wwv_flow_imp.g_varchar2_table(9) := '7320666F756E642E205472792072657068726173696E6720796F757220726571756573742E222C0A202020202020636C65617265643A202246696C7465727320636C65617265642E222C0A202020202020756E73617665643A202253617665206F722063';
wwv_flow_imp.g_varchar2_table(10) := '616E63656C20796F7572206368616E67657320696E2074686520677269642066697273742E222C0A2020202020206572726F723A2022536F6D657468696E672077656E742077726F6E672E20506C656173652074727920616761696E2E222C0A20202020';
wwv_flow_imp.g_varchar2_table(11) := '2020636C65617246696C746572733A2022436C6561722041492066696C74657273222C0A2020202020207472793A20225472793A220A202020207D2C0A2020202066723A207B0A202020202020706C616365686F6C6465723A202244C3A963726976657A';
wwv_flow_imp.g_varchar2_table(12) := '2063652071756520766F757320636865726368657A2C2065782E2074C3A263686573207072696F726974616972657320656E204954206E6F6E207465726D696EC3A96573222C0A2020202020206C6162656C3A202246696C74726572206C61206772696C';
wwv_flow_imp.g_varchar2_table(13) := '6C65206176656320756E6520706872617365222C0A2020202020207375626D69743A202246696C74726572222C0A202020202020636C6561723A202245666661636572222C0A2020202020207468696E6B696E673A2022496E7465727072C3A974617469';
wwv_flow_imp.g_varchar2_table(14) := '6F6E20646520766F7472652064656D616E6465E280A6222C0A2020202020206170706C6965643A202246696C74726573206170706C697175C3A973222C0A2020202020206E6F6E653A2022417563756E2066696C74726520636F72726573706F6E64616E';
wwv_flow_imp.g_varchar2_table(15) := '742E204573736179657A206465207265666F726D756C657220766F7472652064656D616E64652E222C0A202020202020636C65617265643A202246696C74726573207375707072696DC3A9732E222C0A202020202020756E73617665643A2022456E7265';
wwv_flow_imp.g_varchar2_table(16) := '6769737472657A206F7520616E6E756C657A20642761626F726420766F73206D6F64696669636174696F6E732064616E73206C61206772696C6C652E222C0A2020202020206572726F723A2022556E6520657272657572206573742073757276656E7565';
wwv_flow_imp.g_varchar2_table(17) := '2E20566575696C6C657A2072C3A9657373617965722E222C0A202020202020636C65617246696C746572733A202245666661636572206C65732066696C74726573204941222C0A2020202020207472793A20224573736179657A203A220A202020207D0A';
wwv_flow_imp.g_varchar2_table(18) := '20207D3B0A0A2020636F6E7374204F50455241544F525F4C4142454C203D207B0A2020202045513A20223D222C204E45513A2022E289A0222C204C543A20223C222C204C54453A2022E289A4222C2047543A20223E222C204754453A2022E289A5222C0A';
wwv_flow_imp.g_varchar2_table(19) := '20202020433A2022636F6E7461696E73222C204E433A2022646F6573206E6F7420636F6E7461696E222C20533A20227374617274732077697468222C0A20202020494E3A2022696E222C204E494E3A20226E6F7420696E222C204E3A2022697320656D70';
wwv_flow_imp.g_varchar2_table(20) := '7479222C204E4E3A20226973206E6F7420656D707479222C0A202020204245545745454E3A20226265747765656E222C204C4153543A2022696E20746865206C617374222C204E4558543A2022696E20746865206E657874220A20207D3B0A2020636F6E';
wwv_flow_imp.g_varchar2_table(21) := '737420554E49545F4C4142454C203D207B20443A202264617973222C20573A20227765656B73222C204D3A20226D6F6E746873222C20593A2022796561727322207D3B0A0A2020636F6E737420657363203D20287329203D3E20617065782E7574696C2E';
wwv_flow_imp.g_varchar2_table(22) := '65736361706548544D4C28537472696E672873203D3D206E756C6C203F202222203A207329293B0A2020636F6E737420737472697054616773203D20287329203D3E20537472696E672873207C7C202222292E7265706C616365282F3C5B5E3E5D2A3E2F';
wwv_flow_imp.g_varchar2_table(23) := '672C202222292E7472696D28293B0A0A202066756E6374696F6E20666F726D617456616C7565286629207B0A20202020636F6E73742076203D20662E76616C7565207C7C2022223B0A20202020636F6E737420666D7444617465203D20286429203D3E20';
wwv_flow_imp.g_varchar2_table(24) := '2F5E5C647B31347D242F2E74657374286429203F20642E736C69636528302C203429202B20222D22202B20642E736C69636528342C203629202B20222D22202B20642E736C69636528362C203829203A20643B0A2020202069662028662E6F7065726174';
wwv_flow_imp.g_varchar2_table(25) := '6F72203D3D3D20224245545745454E2229207B0A202020202020636F6E7374205B612C20625D203D20762E73706C697428227E22293B0A20202020202072657475726E20662E6461746154797065203D3D3D20224441544522203F20666D744461746528';
wwv_flow_imp.g_varchar2_table(26) := '6129202B202220E280932022202B20666D7444617465286229203A2061202B202220E280932022202B20623B0A202020207D0A2020202069662028662E6F70657261746F72203D3D3D20224C41535422207C7C20662E6F70657261746F72203D3D3D2022';
wwv_flow_imp.g_varchar2_table(27) := '4E4558542229207B0A202020202020636F6E7374205B6E2C20755D203D20762E73706C697428227E22293B0A20202020202072657475726E206E202B20222022202B2028554E49545F4C4142454C5B755D207C7C2075293B0A202020207D0A2020202069';
wwv_flow_imp.g_varchar2_table(28) := '662028662E6F70657261746F72203D3D3D2022494E22207C7C20662E6F70657261746F72203D3D3D20224E494E22292072657475726E20762E73706C697428225C753030303122292E6A6F696E28222C2022293B0A2020202072657475726E20662E6461';
wwv_flow_imp.g_varchar2_table(29) := '746154797065203D3D3D20224441544522203F20666D7444617465287629203A20763B0A20207D0A0A202066756E6374696F6E2077616974466F724772696428726567696F6E49642C20646F6E652C20617474656D7074203D203029207B0A2020202063';
wwv_flow_imp.g_varchar2_table(30) := '6F6E737420726567696F6E203D20617065782E726567696F6E28726567696F6E4964293B0A2020202069662028726567696F6E20262620726567696F6E2E74797065203D3D3D2022496E746572616374697665477269642229207B0A202020202020646F';
wwv_flow_imp.g_varchar2_table(31) := '6E6528726567696F6E293B0A202020207D20656C73652069662028617474656D7074203C20353029207B0A20202020202073657454696D656F7574282829203D3E2077616974466F724772696428726567696F6E49642C20646F6E652C20617474656D70';
wwv_flow_imp.g_varchar2_table(32) := '74202B2031292C20313030293B0A202020207D20656C7365207B0A202020202020617065782E64656275672E6572726F722822494720536D6172742046696C7465723A20726567696F6E202722202B20726567696F6E4964202B202227206973206E6F74';
wwv_flow_imp.g_varchar2_table(33) := '20616E20496E74657261637469766520477269642E22293B0A202020207D0A20207D0A0A202066756E6374696F6E20536D61727446696C74657228726567696F6E2C2073657474696E677329207B0A20202020746869732E726567696F6E203D20726567';
wwv_flow_imp.g_varchar2_table(34) := '696F6E3B0A20202020746869732E696724203D20726567696F6E2E77696467657428293B0A20202020746869732E73657474696E6773203D2073657474696E67733B0A20202020746869732E74203D20544558545B73657474696E67732E6C616E677561';
wwv_flow_imp.g_varchar2_table(35) := '67655D207C7C20544558542E656E3B0A20202020746869732E68696E7473203D207B7D3B0A20202020746869732E62757379203D2066616C73653B0A20202020746869732E72656E64657228293B0A20207D0A0A2020536D61727446696C7465722E7072';
wwv_flow_imp.g_varchar2_table(36) := '6F746F74797065203D207B0A2020202072656E6465722829207B0A202020202020636F6E73742074203D20746869732E743B0A202020202020636F6E7374206964203D20746869732E726567696F6E2E656C656D656E742E61747472282269642229202B';
wwv_flow_imp.g_varchar2_table(37) := '20225F69677366223B0A202020202020636F6E7374206578616D706C6573203D20537472696E6728746869732E73657474696E67732E6578616D706C6573207C7C202222290A20202020202020202E73706C6974282F5C723F5C6E2F292E6D6170282873';
wwv_flow_imp.g_varchar2_table(38) := '29203D3E20732E7472696D2829292E66696C74657228426F6F6C65616E292E736C69636528302C2036293B0A0A202020202020746869732E24726F6F74203D2024280A2020202020202020273C64697620636C6173733D22696773662220726F6C653D22';
wwv_flow_imp.g_varchar2_table(39) := '736561726368223E27202B0A20202020202020202020273C666F726D20636C6173733D22696773662D62617222206E6F76616C69646174653E27202B0A202020202020202020202020273C7370616E20636C6173733D22696773662D737061726B206661';
wwv_flow_imp.g_varchar2_table(40) := '2066612D6D616769632220617269612D68696464656E3D2274727565223E3C2F7370616E3E27202B0A202020202020202020202020273C6C6162656C20636C6173733D22752D56697375616C6C7948696464656E2220666F723D2227202B206964202B20';
wwv_flow_imp.g_varchar2_table(41) := '27223E27202B2065736328742E6C6162656C29202B20223C2F6C6162656C3E22202B0A202020202020202020202020273C696E7075742069643D2227202B206964202B20272220636C6173733D22696773662D696E7075742220747970653D2274657874';
wwv_flow_imp.g_varchar2_table(42) := '22206D61786C656E6774683D2235303022206175746F636F6D706C6574653D226F66662220706C616365686F6C6465723D2227202B0A202020202020202020202020202065736328746869732E73657474696E67732E706C616365686F6C646572207C7C';
wwv_flow_imp.g_varchar2_table(43) := '20742E706C616365686F6C64657229202B2027223E27202B0A202020202020202020202020273C627574746F6E20747970653D22627574746F6E2220636C6173733D22696773662D636C65617222207469746C653D2227202B2065736328742E636C6561';
wwv_flow_imp.g_varchar2_table(44) := '7229202B20272220617269612D6C6162656C3D2227202B2065736328742E636C65617229202B2027222068696464656E3E27202B0A2020202020202020202020202020273C7370616E20636C6173733D2266612066612D74696D65732220617269612D68';
wwv_flow_imp.g_varchar2_table(45) := '696464656E3D2274727565223E3C2F7370616E3E3C2F627574746F6E3E27202B0A202020202020202020202020273C627574746F6E20747970653D227375626D69742220636C6173733D22742D427574746F6E20742D427574746F6E2D2D686F74206967';
wwv_flow_imp.g_varchar2_table(46) := '73662D7375626D6974223E3C7370616E20636C6173733D22742D427574746F6E2D6C6162656C223E27202B2065736328742E7375626D697429202B20223C2F7370616E3E3C2F627574746F6E3E22202B0A20202020202020202020223C2F666F726D3E22';
wwv_flow_imp.g_varchar2_table(47) := '202B0A20202020202020202020286578616D706C65732E6C656E6774680A2020202020202020202020203F20273C64697620636C6173733D22696773662D6578616D706C6573223E3C7370616E20636C6173733D22696773662D6578616D706C65732D6C';
wwv_flow_imp.g_varchar2_table(48) := '6162656C223E27202B2065736328742E74727929202B20223C2F7370616E3E22202B0A20202020202020202020202020206578616D706C65732E6D617028286529203D3E20273C627574746F6E20747970653D22627574746F6E2220636C6173733D2269';
wwv_flow_imp.g_varchar2_table(49) := '6773662D63686970223E27202B20657363286529202B20223C2F627574746F6E3E22292E6A6F696E28222229202B20223C2F6469763E220A2020202020202020202020203A20222229202B0A20202020202020202020273C64697620636C6173733D2269';
wwv_flow_imp.g_varchar2_table(50) := '6773662D7374617475732220617269612D6C6976653D22706F6C697465223E3C2F6469763E27202B0A2020202020202020223C2F6469763E220A202020202020293B0A0A202020202020746869732E6967242E6265666F726528746869732E24726F6F74';
wwv_flow_imp.g_varchar2_table(51) := '293B0A202020202020746869732E24696E707574203D20746869732E24726F6F742E66696E6428222E696773662D696E70757422293B0A202020202020746869732E24737461747573203D20746869732E24726F6F742E66696E6428222E696773662D73';
wwv_flow_imp.g_varchar2_table(52) := '746174757322293B0A202020202020746869732E24636C656172203D20746869732E24726F6F742E66696E6428222E696773662D636C65617222293B0A0A202020202020746869732E24726F6F742E6F6E28227375626D6974222C20222E696773662D62';
wwv_flow_imp.g_varchar2_table(53) := '6172222C20286529203D3E207B20652E70726576656E7444656661756C7428293B20746869732E61736B28746869732E24696E7075742E76616C2829293B207D293B0A202020202020746869732E24726F6F742E6F6E2822636C69636B222C20222E6967';
wwv_flow_imp.g_varchar2_table(54) := '73662D63686970222C20286529203D3E207B0A2020202020202020636F6E73742071203D202428652E63757272656E74546172676574292E7465787428293B0A2020202020202020746869732E24696E7075742E76616C2871292E747269676765722822';
wwv_flow_imp.g_varchar2_table(55) := '696E70757422293B0A2020202020202020746869732E61736B2871293B0A2020202020207D293B0A202020202020746869732E24726F6F742E6F6E2822696E707574222C20222E696773662D696E707574222C202829203D3E20746869732E24636C6561';
wwv_flow_imp.g_varchar2_table(56) := '722E70726F70282268696464656E222C2021746869732E24696E7075742E76616C282929293B0A202020202020746869732E24636C6561722E6F6E2822636C69636B222C202829203D3E207B20746869732E24696E7075742E76616C282222292E747269';
wwv_flow_imp.g_varchar2_table(57) := '676765722822696E70757422292E747269676765722822666F63757322293B207D293B0A202020202020746869732E24726F6F742E6F6E2822636C69636B222C20222E696773662D7265736574222C202829203D3E20746869732E6170706C79285B5D2C';
wwv_flow_imp.g_varchar2_table(58) := '206E756C6C2C207472756529293B0A202020207D2C0A0A20202020677269644D6F64656C2829207B0A202020202020747279207B0A2020202020202020636F6E73742076696577203D20746869732E6967242E696E746572616374697665477269642822';
wwv_flow_imp.g_varchar2_table(59) := '6765745669657773222C2022677269642229207C7C20746869732E6967242E696E74657261637469766547726964282267657443757272656E745669657722293B0A202020202020202072657475726E207669657720262620766965772E6D6F64656C3B';
wwv_flow_imp.g_varchar2_table(60) := '0A2020202020207D20636174636820286529207B0A202020202020202072657475726E206E756C6C3B0A2020202020207D0A202020207D2C0A0A202020202F2F204465736372696265207468652066696C74657261626C6520636F6C756D6E733B207465';
wwv_flow_imp.g_varchar2_table(61) := '787420636F6C756D6E73206765742061206665772073616D706C652076616C7565732061732068696E74732E0A20202020636F6C756D6E732829207B0A202020202020636F6E737420636F6E666967203D20746869732E6967242E696E74657261637469';
wwv_flow_imp.g_varchar2_table(62) := '76654772696428226F7074696F6E222C2022636F6E66696722293B0A202020202020636F6E7374206D6F64656C203D20746869732E677269644D6F64656C28293B0A202020202020636F6E737420636F6C73203D205B5D3B0A0A20202020202028636F6E';
wwv_flow_imp.g_varchar2_table(63) := '6669672E636F6C756D6E73207C7C205B5D292E666F72456163682828636F6C29203D3E207B0A2020202020202020636F6E7374206C6162656C203D2073747269705461677328636F6C2E6C6162656C207C7C2028636F6C2E68656164696E672026262063';
wwv_flow_imp.g_varchar2_table(64) := '6F6C2E68656164696E672E68656164696E6729293B0A20202020202020206966202821636F6C2E6E616D65207C7C20216C6162656C207C7C20636F6C2E7370656369616C54797065207C7C20636F6C2E7669727475616C292072657475726E3B0A202020';
wwv_flow_imp.g_varchar2_table(65) := '202020202069662028636F6C2E666561747572657320262620636F6C2E66656174757265732E66696C746572203D3D3D2066616C7365292072657475726E3B0A0A2020202020202020636F6E73742074797065203D20537472696E672828636F6C2E6669';
wwv_flow_imp.g_varchar2_table(66) := '6C74657220262620636F6C2E66696C7465722E646174615479706529207C7C20636F6C2E6461746154797065207C7C2022564152434841523222292E746F55707065724361736528293B0A2020202020202020636F6E737420656E747279203D207B206E';
wwv_flow_imp.g_varchar2_table(67) := '616D653A20636F6C2E6E616D652C206C6162656C3A206C6162656C2C20747970653A2074797065207D3B0A0A20202020202020206966202874797065203D3D3D2022564152434841523222202626206D6F64656C29207B0A20202020202020202020636F';
wwv_flow_imp.g_varchar2_table(68) := '6E7374207365656E203D20746869732E68696E74735B636F6C2E6E616D655D207C7C2028746869732E68696E74735B636F6C2E6E616D655D203D206E6577205365742829293B0A202020202020202020206D6F64656C2E666F7245616368282872656329';
wwv_flow_imp.g_varchar2_table(69) := '203D3E207B0A2020202020202020202020206C65742076203D206D6F64656C2E67657456616C7565287265632C20636F6C2E6E616D65293B0A202020202020202020202020696620287620262620747970656F662076203D3D3D20226F626A6563742229';
wwv_flow_imp.g_varchar2_table(70) := '2076203D20762E6420213D206E756C6C203F20762E64203A20762E763B0A202020202020202020202020696620287620213D206E756C6C202626207620213D3D20222220262620537472696E672876292E6C656E677468203C3D204D41585F48494E545F';
wwv_flow_imp.g_varchar2_table(71) := '4C454E475448202626207365656E2E73697A65203C3D204D41585F48494E545329207365656E2E61646428537472696E67287629293B0A202020202020202020207D293B0A20202020202020202020696620287365656E2E73697A65203E203020262620';
wwv_flow_imp.g_varchar2_table(72) := '7365656E2E73697A65203C3D204D41585F48494E54532920656E7472792E73616D706C6573203D2041727261792E66726F6D287365656E293B0A20202020202020207D0A2020202020202020636F6C732E7075736828656E747279293B0A202020202020';
wwv_flow_imp.g_varchar2_table(73) := '7D293B0A20202020202072657475726E20636F6C733B0A202020207D2C0A0A2020202061736B287175657374696F6E29207B0A2020202020207175657374696F6E203D20537472696E67287175657374696F6E207C7C202222292E7472696D28293B0A20';
wwv_flow_imp.g_varchar2_table(74) := '202020202069662028217175657374696F6E207C7C20746869732E62757379292072657475726E3B0A0A202020202020636F6E7374206D6F64656C203D20746869732E677269644D6F64656C28293B0A202020202020696620286D6F64656C202626206D';
wwv_flow_imp.g_varchar2_table(75) := '6F64656C2E69734368616E676564202626206D6F64656C2E69734368616E676564282929207B0A2020202020202020746869732E6D65737361676528746869732E742E756E73617665642C20227761726E696E6722293B0A202020202020202072657475';
wwv_flow_imp.g_varchar2_table(76) := '726E3B0A2020202020207D0A0A202020202020746869732E62757379203D20747275653B0A202020202020746869732E24726F6F742E616464436C617373282269732D6275737922293B0A202020202020746869732E6D65737361676528273C7370616E';
wwv_flow_imp.g_varchar2_table(77) := '20636C6173733D22696773662D646F74732220617269612D68696464656E3D2274727565223E3C693E3C2F693E3C693E3C2F693E3C693E3C2F693E3C2F7370616E3E27202B2065736328746869732E742E7468696E6B696E67292C2022696E666F222C20';
wwv_flow_imp.g_varchar2_table(78) := '74727565293B0A0A202020202020617065782E7365727665722E706C7567696E28746869732E73657474696E67732E616A61784964656E7469666965722C207B0A20202020202020207830313A207175657374696F6E2C0A2020202020202020705F636C';
wwv_flow_imp.g_varchar2_table(79) := '6F625F30313A204A534F4E2E737472696E6769667928746869732E636F6C756D6E732829290A2020202020207D292E7468656E282872657329203D3E207B0A20202020202020206966202821726573207C7C20217265732E7375636365737329207B0A20';
wwv_flow_imp.g_varchar2_table(80) := '202020202020202020746869732E6D6573736167652828726573202626207265732E6D65737361676529207C7C20746869732E742E6572726F722C20226572726F7222293B0A2020202020202020202072657475726E3B0A20202020202020207D0A2020';
wwv_flow_imp.g_varchar2_table(81) := '20202020202069662028217265732E66696C746572732E6C656E67746820262620217265732E73656172636829207B0A20202020202020202020746869732E6D65737361676528746869732E742E6E6F6E652C20227761726E696E6722293B0A20202020';
wwv_flow_imp.g_varchar2_table(82) := '20202020202072657475726E3B0A20202020202020207D0A2020202020202020746869732E6170706C79287265732E66696C746572732C207265732E736561726368293B0A2020202020202020746869732E73686F77526573756C7428726573293B0A20';
wwv_flow_imp.g_varchar2_table(83) := '20202020207D292E6361746368282865727229203D3E207B0A2020202020202020617065782E64656275672E6572726F722822494720536D6172742046696C746572222C20657272293B0A2020202020202020746869732E6D6573736167652874686973';
wwv_flow_imp.g_varchar2_table(84) := '2E742E6572726F722C20226572726F7222293B0A2020202020207D292E616C77617973282829203D3E207B0A2020202020202020746869732E62757379203D2066616C73653B0A2020202020202020746869732E24726F6F742E72656D6F7665436C6173';
wwv_flow_imp.g_varchar2_table(85) := '73282269732D6275737922293B0A2020202020207D293B0A202020207D2C0A0A202020202F2F205265706C616365207468652063757272656E742066696C74657273207769746820746865206E6577206F6E65732C2072656672657368696E6720746865';
wwv_flow_imp.g_varchar2_table(86) := '2067726964206F6E63652E0A202020206170706C792866696C746572732C207365617263682C20616E6E6F756E6365436C65617229207B0A202020202020636F6E737420696724203D20746869732E6967243B0A202020202020636F6E73742065786973';
wwv_flow_imp.g_varchar2_table(87) := '74696E67203D20286967242E696E74657261637469766547726964282267657446696C746572732229207C7C205B5D290A20202020202020202E66696C74657228286629203D3E20662E696420262620662E6F7065726174696F6E20213D3D2022642229';
wwv_flow_imp.g_varchar2_table(88) := '0A20202020202020202E6D617028286629203D3E20662E6964293B0A0A202020202020636F6E7374207374657073203D205B5D3B0A2020202020206578697374696E672E666F7245616368282866696429203D3E2073746570732E7075736828286F7074';
wwv_flow_imp.g_varchar2_table(89) := '7329203D3E206967242E696E74657261637469766547726964282264656C65746546696C746572222C206669642C206F7074732929293B0A20202020202066696C746572732E666F724561636828286629203D3E2073746570732E7075736828286F7074';
wwv_flow_imp.g_varchar2_table(90) := '7329203D3E206967242E696E74657261637469766547726964282261646446696C746572222C207B0A2020202020202020747970653A2022636F6C756D6E222C0A2020202020202020636F6C756D6E547970653A2022636F6C756D6E222C0A2020202020';
wwv_flow_imp.g_varchar2_table(91) := '202020636F6C756D6E4E616D653A20662E636F6C756D6E4E616D652C0A20202020202020206F70657261746F723A20662E6F70657261746F722C0A202020202020202076616C75653A20662E76616C7565207C7C2022222C0A2020202020202020697343';
wwv_flow_imp.g_varchar2_table(92) := '61736553656E7369746976653A2066616C73650A2020202020207D2C206F7074732929293B0A2020202020206966202873656172636829207B0A202020202020202073746570732E7075736828286F70747329203D3E206967242E696E74657261637469';
wwv_flow_imp.g_varchar2_table(93) := '766547726964282261646446696C746572222C207B20747970653A2022726F77222C2076616C75653A207365617263682C2069734361736553656E7369746976653A2066616C7365207D2C206F70747329293B0A2020202020207D0A0A20202020202073';
wwv_flow_imp.g_varchar2_table(94) := '746570732E666F72456163682828737465702C206929203D3E207B0A2020202020202020636F6E7374206C617374203D2069203D3D3D2073746570732E6C656E677468202D20313B0A202020202020202073746570287B20736176653A206C6173742C20';
wwv_flow_imp.g_varchar2_table(95) := '72656672657368446174613A206C6173742C20736B69704E6F4368616E676573436865636B3A2074727565207D293B0A2020202020207D293B0A0A20202020202069662028616E6E6F756E6365436C65617229207B0A2020202020202020746869732E6D';
wwv_flow_imp.g_varchar2_table(96) := '6573736167652865736328746869732E742E636C6561726564292C2022696E666F222C2074727565293B0A2020202020207D0A202020207D2C0A0A2020202073686F77526573756C742872657329207B0A202020202020636F6E7374206368697073203D';
wwv_flow_imp.g_varchar2_table(97) := '207265732E66696C746572732E6D617028286629203D3E0A2020202020202020273C6C6920636C6173733D22696773662D66696C746572223E3C7374726F6E673E27202B2065736328662E6C6162656C29202B20223C2F7374726F6E673E2022202B0A20';
wwv_flow_imp.g_varchar2_table(98) := '20202020202020657363284F50455241544F525F4C4142454C5B662E6F70657261746F725D207C7C20662E6F70657261746F7229202B0A202020202020202028662E6F70657261746F72203D3D3D20224E22207C7C20662E6F70657261746F72203D3D3D';
wwv_flow_imp.g_varchar2_table(99) := '20224E4E22203F202222203A2022203C7370616E3E22202B2065736328666F726D617456616C756528662929202B20223C2F7370616E3E2229202B20223C2F6C693E220A202020202020293B0A202020202020696620287265732E736561726368292063';
wwv_flow_imp.g_varchar2_table(100) := '686970732E7075736828273C6C6920636C6173733D22696773662D66696C746572223E3C7370616E20636C6173733D2266612066612D7365617263682220617269612D68696464656E3D2274727565223E3C2F7370616E3E203C7370616E3E27202B2065';
wwv_flow_imp.g_varchar2_table(101) := '7363287265732E73656172636829202B20223C2F7370616E3E3C2F6C693E22293B0A0A202020202020746869732E6D657373616765280A2020202020202020273C64697620636C6173733D22696773662D726573756C74223E27202B0A20202020202020';
wwv_flow_imp.g_varchar2_table(102) := '202020273C7370616E20636C6173733D22696773662D726573756C742D7469746C65223E3C7370616E20636C6173733D2266612066612D636865636B2D636972636C652220617269612D68696464656E3D2274727565223E3C2F7370616E3E27202B0A20';
wwv_flow_imp.g_varchar2_table(103) := '2020202020202020202020657363287265732E73756D6D617279207C7C20746869732E742E6170706C69656429202B20223C2F7370616E3E22202B0A20202020202020202020273C756C20636C6173733D22696773662D66696C74657273223E27202B20';
wwv_flow_imp.g_varchar2_table(104) := '63686970732E6A6F696E28222229202B20223C2F756C3E22202B0A20202020202020202020273C627574746F6E20747970653D22627574746F6E2220636C6173733D22696773662D7265736574223E27202B2065736328746869732E742E636C65617246';
wwv_flow_imp.g_varchar2_table(105) := '696C7465727329202B20223C2F627574746F6E3E22202B0A2020202020202020223C2F6469763E222C0A20202020202020202273756363657373222C0A2020202020202020747275650A202020202020293B0A202020207D2C0A0A202020206D65737361';
wwv_flow_imp.g_varchar2_table(106) := '67652868746D6C2C206B696E642C20697348746D6C29207B0A202020202020746869732E247374617475730A20202020202020202E617474722822646174612D6B696E64222C206B696E64290A20202020202020202E68746D6C28697348746D6C203F20';
wwv_flow_imp.g_varchar2_table(107) := '68746D6C203A206573632868746D6C29293B0A202020207D0A20207D3B0A0A20202F2F20456E74727920706F696E742063616C6C6564206279207468652064796E616D696320616374696F6E202872656E6465722070726F6365647572653A2066756E63';
wwv_flow_imp.g_varchar2_table(108) := '74696F6E5F6E616D65290A202077696E646F772E6967536D61727446696C746572496E6974203D2066756E6374696F6E202873657474696E677329207B0A20202020636F6E7374206461203D2074686973207C7C207B7D3B0A202020206C657420726567';
wwv_flow_imp.g_varchar2_table(109) := '696F6E4964203D2073657474696E67732026262073657474696E67732E726567696F6E49643B0A0A202020206966202821726567696F6E49642026262064612E6166666563746564456C656D656E74732026262064612E6166666563746564456C656D65';
wwv_flow_imp.g_varchar2_table(110) := '6E74732E6C656E67746829207B0A202020202020726567696F6E4964203D2064612E6166666563746564456C656D656E74732E666972737428292E617474722822696422293B0A202020207D0A202020206966202821726567696F6E496429207B0A2020';
wwv_flow_imp.g_varchar2_table(111) := '20202020636F6E7374206669727374203D202428222E612D494722292E636C6F7365737428222E6A732D617065782D726567696F6E22292E666972737428293B0A202020202020726567696F6E4964203D2066697273742E617474722822696422293B0A';
wwv_flow_imp.g_varchar2_table(112) := '202020207D0A202020206966202821726567696F6E496429207B0A202020202020617065782E64656275672E6572726F722822494720536D6172742046696C7465723A206E6F20496E746572616374697665204772696420726567696F6E20666F756E64';
wwv_flow_imp.g_varchar2_table(113) := '2E22293B0A20202020202072657475726E3B0A202020207D0A2020202073657474696E6773203D20242E657874656E64287B20616A61784964656E7469666965723A2064612E616374696F6E2026262064612E616374696F6E2E616A61784964656E7469';
wwv_flow_imp.g_varchar2_table(114) := '66696572207D2C2073657474696E6773293B0A0A2020202077616974466F724772696428726567696F6E49642C2028726567696F6E29203D3E207B0A20202020202069662028726567696F6E2E656C656D656E742E646174612822696773662229292072';
wwv_flow_imp.g_varchar2_table(115) := '657475726E3B0A202020202020726567696F6E2E656C656D656E742E64617461282269677366222C206E657720536D61727446696C74657228726567696F6E2C2073657474696E677329293B0A202020207D293B0A20207D3B0A7D2928617065782C2061';
wwv_flow_imp.g_varchar2_table(116) := '7065782E6A5175657279293B0A';
null;
end;
/
begin
wwv_flow_imp_shared.create_plugin_file(
 p_id=>wwv_flow_imp.id(6005685005095)
,p_plugin_id=>wwv_flow_imp.id(5072674005093)
,p_file_name=>'ig-smartfilter/js/ig-smartfilter.js'
,p_mime_type=>'text/javascript'
,p_file_charset=>'utf-8'
,p_file_content=>wwv_flow_imp.varchar2_to_blob(wwv_flow_imp.g_varchar2_table)
);
end;
/
prompt --application/end_environment
begin
wwv_flow_imp.import_end(p_auto_install_sup_obj => nvl(wwv_flow_application_install.get_auto_install_sup_obj, false)
);
commit;
end;
/
set verify on feedback on define on
prompt  ...done
