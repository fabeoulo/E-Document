<%@page contentType="text/html" pageEncoding="UTF-8"%>
<%@ taglib prefix="c" uri="http://java.sun.com/jsp/jstl/core"%>
<%@ taglib prefix="sec" uri="http://www.springframework.org/security/tags" %>

<sec:authentication var="user" property="principal" />
<sec:authorize access="hasRole('ADMIN')"  var="isAdmin" />
<sec:authorize access="hasRole('USER')"  var="isUser" />
<sec:authorize access="hasRole('OPER')"  var="isOper" />
<sec:authorize access="hasRole('AUTHOR')"  var="isAuthor" />
<sec:authorize access="hasRole('CONTRIBUTOR')"  var="isContributor" />
<sec:authorize access="hasRole('GUEST')"  var="isGuest" />
<style>
    .permission-hint{
        color: red;
    }
    .ui-jqgrid .ui-jqdialog {
        color: red;
    }

    .DataTD .ui-widget-content{
        width: 60%;
    }

    .CaptionTD{
        width: 30%;
    }

    .danger{
        color: red;
    }
    .hide-emptyName-flow{
        color: transparent;
    }
    .noselect {
        -webkit-touch-callout: none; /* iOS Safari */
        -webkit-user-select: none; /* Safari */
        -khtml-user-select: none; /* Konqueror HTML */
        -moz-user-select: none; /* Firefox */
        -ms-user-select: none; /* Internet Explorer/Edge */
        user-select: none; /* Non-prefixed version, currently
                              supported by Chrome and Opera */
    }
</style>

<script src="<c:url value="/js/urlParamGetter.js" />"></script>
<script src="<c:url value="/js/jqgrid-custom-select-option-reader.js" />"></script>
<script src="<c:url value="/js/jqgrid-custom-setting.js" />"></script>
<script src="<c:url value="/webjars/free-jqgrid/4.15.5/plugins/jquery.jqgrid.showhidecolumnmenu.js" />"></script>
<script src="<c:url value="/js/jquery.blockUI.js" />"></script>
<script src="<c:url value="/js/worktime-setting/column-selector-autofill.js" />"></script>
<script src="<c:url value="/js/worktime-setting/column-setting.js" />"></script>
<script src="<c:url value="/js/worktime-setting/column-validator.js" />"></script>
<script src="<c:url value="/webjars/github-com-johnculviner-jquery-fileDownload/1.4.6/src/Scripts/jquery.fileDownload.js" />"></script>
<script src="<c:url value="/js/worktime-setting/column-custom-callback.js" />"></script>
<script src="<c:url value="/js/jquery.multi-select.js" />"></script>

<script>
    $(function () {
        //保持Edit完畢的scroll position
        var scrollPosition = 0;
        //Grid主體
        var grid = $("#list");
        //依照單位分辨可編輯欄位和不可編輯欄位
        var unitName = '${user.unit.name}';
        var modifyColumns = ${isAdmin || isAuthor || isContributor || isOper} ? getColumn() : [];
        var columnEditableInsetting = modifyColumns.length > 0;

        //User who can only update the worktime
        var isUpdatable = ${isAdmin || isAuthor || isContributor || isOper} && columnEditableInsetting;

        //User who can fully CRUD the worktime.
        var isFullTableControllable = ${isAdmin || isOper || isAuthor} && columnEditableInsetting;

        var editableColumns, readonlyColumns;

        //給使用者隱藏欄位使用(可隱藏非自己部門負責的欄位)
        var toggle_value = false;

        //版本讀取，避免多人同時編輯覆蓋
        var selected_row_revision;
        var table_current_revision;

        var selected_row_formula_id, selected_row_level_id;

        //Set param into jqgrid-custom-select-option-reader.js and get option by param selectOptions
        //You can get the floor select options and it's formatter function
        //ex: floor selector -> floor and floor_func

        setSelectOptions({
            rootUrl: "<c:url value="/" />",
            columnInfo: [
                {name: "businessGroup", isNullable: false},
                {name: "workCenter", isNullable: false},
                {name: "floor", isNullable: false},
                {name: "user", nameprefix: "spe_", isNullable: false, dataToServer: "SPE"},
                {name: "user", nameprefix: "ee_", isNullable: false, dataToServer: "EE"},
                {name: "user", nameprefix: "qc_", isNullable: false, dataToServer: "QC"},
                {name: "user", nameprefix: "mpm_", isNullable: true, dataToServer: "MPM"},
                {name: "type", isNullable: false},
                {name: "flow", nameprefix: "bab_", isNullable: true, dataToServer: "1"},
                {name: "flow", nameprefix: "test_", isNullable: true, dataToServer: "3"},
                {name: "flow", nameprefix: "pkg_", isNullable: true, dataToServer: "2"},
                {name: "preAssy", isNullable: true},
                {name: "pending", isNullable: false},
                {name: "remark", isNullable: false},
                {name: "cobots", isNullable: false},
                {name: "cartonlabel", isNullable: false},
                {name: "outlabel", isNullable: false}
            ]
        });

        var cobotsFormatter = function (cellvalue, options, rowObject) {
            if (cellvalue.length == 0) {
                return '';
            }
            const strArr = cellvalue.map(c => {
                if (c.name) {
                    return c.name;
                } else {
                    return (selectOptions["cobots_options"]).get(c);
                }
            });
            return strArr.join(',')
        };

        var hideEmptyBabFlow = function (rowId, val, rawObject) {
            if (val == 111) {
                return " class='hide-emptyName-flow noselect'";
            }
        };

        var checkRevision = function (form) {
            selected_row_revision = getRowRevision();
            if (selected_row_revision > table_current_revision) {
                closeEditDialogWhenError("此欄位有新的版本，請重新整理");
                return false;
            }
        };

        var before_add = function (postdata, formid) {
            var checkResult = add_edit_check_incommon(postdata, formid);

            if (checkResult.length !== 0) {
                errorTextFormatF(checkResult); //field // code
                return [false, "There are some errors in the entered data. Hover over the error icons for details."];
            } else {
                var formulaFieldInfo = getFormulaCheckboxField();
                var levelFieldInfo = getLevelCheckboxField();

//                return [false, "Saved."]; //--For debug validator
                $.extend(postdata, formulaFieldInfo);
                $.extend(postdata, levelFieldInfo);
                return [true, "saved"];
            }
        };

        var before_edit = function (postdata, formid) {
            var checkResult = add_edit_check_incommon(postdata, formid);

            if (checkResult.length !== 0) {
                errorTextFormatF(checkResult); //field // code
                return [false, "There are some errors in the entered data. Hover over the error icons for details."];
            } else {
                //儲存前再check一次版本，給予覆蓋or取消的選擇
                var revision_number = getRowRevision();
                if (revision_number != selected_row_revision) {
                    return [false, "欄位版本已經被修改，請重新整理檢視新版本"];
                } else {
                    var formulaFieldInfo = getFormulaCheckboxField();
                    formulaFieldInfo["worktimeFormulaSettings[0].id"] = selected_row_formula_id;
                    formulaFieldInfo["worktimeFormulaSettings[0].worktime.id"] = postdata.id;
                    var levelFieldInfo = getLevelCheckboxField();
                    levelFieldInfo["worktimeLevelSettings[0].id"] = selected_row_level_id;
                    levelFieldInfo["worktimeLevelSettings[0].worktime.id"] = postdata.id;

//                return [false, "Saved."]; //--For debug validator
                    $.extend(postdata, formulaFieldInfo);
                    $.extend(postdata, levelFieldInfo);
                    return [true, "saved"];
                }
            }
        };

        function add_edit_check_incommon(postdata, formid) {
            clearCheckErrorIcon();
            var checkResult = checkFlowIsValid(postdata, formid);

            var fieldCheckResult = fieldCheckField(postdata, formid);
            var roomLevelCheckResult = checkLevelIsValid(postdata);

            checkResult = checkResult.concat(fieldCheckResult).concat(roomLevelCheckResult);
            return checkResult;
        }

        var showServerModifyMessage = function (response, postdata) {
            if (response.status == 200 || response.status == 201) {
                alert("Success");
                return [true, ''];
            }
        };

        var labelOuter_events = [
            {
                type: 'change',
                fn: function (e) {
                    if (this.value == 1) {
                        $('#tr_labelOuterCustom').removeClass("ui-state-disabled hidden");
                    } else {
                        $('#tr_labelOuterCustom').addClass("ui-state-disabled hidden");
                        $('#labelOuterCustom').value = "";
                    }
                }
            }
        ];
        var labelCarton_events = [
            {
                type: 'change',
                fn: function (e) {
                    if (this.value == 1) {
                        $('#tr_labelCartonCustom').removeClass("ui-state-disabled hidden");
                    } else {
                        $('#tr_labelCartonCustom').addClass("ui-state-disabled hidden");
                        $('#labelCartonCustom').value = "";
                    }
                }
            }
        ];

        //Jqgrid initialize.
        grid.jqGrid({
            url: '<c:url value="/Worktime/read" />',
            datatype: 'json',
            mtype: 'GET',
//            guiStyle: "bootstrap",
            autoencode: true,
            colModel: [
                {label: 'id', name: "id", width: 60, frozen: true, hidden: false, key: true, search: true, searchrules: number_search_rule, searchoptions: search_decimal_options, editable: true, editrules: {edithidden: true}, editoptions: {readonly: 'readonly', disabled: true, defaultValue: "0"}},
                {label: 'Model', name: "modelName", frozen: true, editable: true, searchrules: {required: true}, searchoptions: search_string_options, editrules: {required: true}, editoptions: {dataEvents: upperCase_event}, formoptions: required_form_options},
                {label: 'TYPE', name: "type.id", edittype: "select", editoptions: {value: selectOptions["type"]}, formatter: selectOptions["type_func"], width: 100, searchrules: {required: true}, stype: "select", searchoptions: {value: selectOptions["type"], sopt: ['eq']}},
                {label: 'BU', name: "businessGroup.id", edittype: "select", editoptions: {value: selectOptions["businessGroup"], dataEvents: businessGroup_select_event}, formatter: selectOptions["businessGroup_func"], width: 100, searchrules: {required: true}, stype: "select", searchoptions: {value: selectOptions["businessGroup"], sopt: ['eq']}},
                {label: 'Work Center', name: "workCenter.id", edittype: "select", editoptions: {value: selectOptions["workCenter"]}, formatter: selectOptions["workCenter_func"], width: 100, searchrules: {required: true}, stype: "select", searchoptions: {value: selectOptions["workCenter"], sopt: ['eq']}},
                {label: 'ProductionWT', name: "productionWt", width: 120, searchrules: number_search_rule, searchoptions: search_decimal_options, formoptions: {elmsuffix: addFormulaCheckbox("productionWt")}, editrules: {number: true}, editoptions: {defaultValue: '0'}},
                {label: 'Setup Time', name: "setupTime", width: 100, searchrules: number_search_rule, searchoptions: search_decimal_options, formoptions: {elmsuffix: addFormulaCheckbox("setupTime")}, editrules: {number: true}, editoptions: {defaultValue: '0'}},
                {label: 'preAssy(PI)', name: "pi", width: 100, searchrules: number_search_rule, searchoptions: search_decimal_options, formoptions: {elmsuffix: addLevelCheckbox("pi")}, editrules: {number: true, required: true}, editoptions: {defaultValue: '0'}},
                {label: 'SL', name: "seal", width: 60, searchrules: number_search_rule, searchoptions: search_decimal_options, formoptions: {elmsuffix: addLevelCheckbox("seal")}, editrules: {number: true, required: true}, editoptions: {defaultValue: '0'}},
                {label: 'SL1', name: "seal1", width: 60, searchrules: number_search_rule, searchoptions: search_decimal_options, formoptions: {elmsuffix: addLevelCheckbox("seal1")}, editrules: {number: true, required: true}, editoptions: {defaultValue: '0'}},
                {label: 'OB', name: "opticalBonding", width: 60, searchrules: number_search_rule, searchoptions: search_decimal_options, formoptions: {elmsuffix: addLevelCheckbox("opticalBonding")}, editrules: {number: true, required: true}, editoptions: {defaultValue: '0'}},
                {label: 'OB1', name: "opticalBonding1", width: 60, searchrules: number_search_rule, searchoptions: search_decimal_options, formoptions: {elmsuffix: addLevelCheckbox("opticalBonding1")}, editrules: {number: true, required: true}, editoptions: {defaultValue: '0'}},
                {label: 'OB2', name: "opticalBonding2", width: 60, searchrules: number_search_rule, searchoptions: search_decimal_options, formoptions: {elmsuffix: addLevelCheckbox("opticalBonding2")}, editrules: {number: true, required: true}, editoptions: {defaultValue: '0'}},
                {label: '壓力鍋', name: "pressureCooker", width: 100, searchrules: {required: true}, searchoptions: search_string_options, edittype: "select", editoptions: {value: "Y:Y;N:N", defaultValue: 'N'}},
                {label: '壓力鍋 Cost', name: "pressureCookerCost", width: 100, searchrules: number_search_rule, searchoptions: search_decimal_options, formoptions: {elmsuffix: addLevelCheckbox("pressureCookerCost")}, editrules: {number: true, required: true}, editoptions: {defaultValue: '0'}},
                {label: '高亮HB', name: "highBright", width: 100, searchrules: number_search_rule, searchoptions: search_decimal_options, formoptions: {elmsuffix: addLevelCheckbox("highBright")}, editrules: {number: true, required: true}, editoptions: {defaultValue: '0'}},
                {label: 'AR film attachment', name: "arFilmAttachment", width: 120, searchrules: number_search_rule, searchoptions: search_decimal_options, formoptions: {elmsuffix: addLevelCheckbox("arFilmAttachment")}, editrules: {number: true, required: true}, editoptions: {defaultValue: '0'}},
                {label: 'CleanPanel', name: "cleanPanel", width: 100, searchrules: number_search_rule, searchoptions: search_decimal_options, formoptions: {elmsuffix: addLevelCheckbox("cleanPanel")}, editrules: {number: true, required: true}, editoptions: {defaultValue: '0'}},
                {label: '組裝', name: "assy", width: 100, searchrules: number_search_rule, searchoptions: search_decimal_options, formoptions: {elmsuffix: addLevelCheckbox("assy")}, editrules: {number: true, required: true}, editoptions: {defaultValue: '0'}},
                {label: '封/貼前框ASSY1', name: "bondedSealingFrame", width: 100, searchrules: number_search_rule, searchoptions: search_decimal_options, formoptions: {elmsuffix: addLevelCheckbox("bondedSealingFrame")}, editrules: {number: true, required: true}, editoptions: {defaultValue: '0'}},
                {label: 'ASSY2', name: "assy2", width: 100, searchrules: number_search_rule, searchoptions: search_decimal_options, formoptions: {elmsuffix: addLevelCheckbox("assy2")}, editrules: {number: true, required: true}, editoptions: {defaultValue: '0'}},
                {label: 'T1', name: "t1", width: 60, searchrules: number_search_rule, searchoptions: search_decimal_options, formoptions: {elmsuffix: addLevelCheckbox("t1")}, editrules: {number: true, required: true}, editoptions: {defaultValue: '0'}},
                {label: 'T2', name: "t2", width: 60, searchrules: number_search_rule, searchoptions: search_decimal_options, formoptions: {elmsuffix: addLevelCheckbox("t2")}, editrules: {number: true, required: true}, editoptions: {defaultValue: '0'}},
                {label: 'T3', name: "t3", width: 60, searchrules: number_search_rule, searchoptions: search_decimal_options, formoptions: {elmsuffix: addLevelCheckbox("t3")}, editrules: {number: true, required: true}, editoptions: {defaultValue: '0'}},
                {label: 'Packing', name: "packing", width: 100, searchrules: number_search_rule, searchoptions: search_decimal_options, formoptions: {elmsuffix: addLevelCheckbox("packing")}, editrules: {number: true, required: true}, editoptions: {defaultValue: '0'}},
                {label: 'Up_BI_RI', name: "upBiRi", width: 100, searchrules: number_search_rule, searchoptions: search_decimal_options, formoptions: {elmsuffix: addLevelCheckbox("upBiRi")}, editrules: {number: true, required: true}, editoptions: {defaultValue: '0'}},
                {label: 'Down_BI_RI', name: "downBiRi", width: 100, searchrules: number_search_rule, searchoptions: search_decimal_options, formoptions: {elmsuffix: addLevelCheckbox("downBiRi")}, editrules: {number: true, required: true}, editoptions: {defaultValue: '0'}},
                {label: 'BI Cost', name: "biCost", width: 100, searchrules: number_search_rule, searchoptions: search_decimal_options, formoptions: {elmsuffix: addLevelCheckbox("biCost")}, editrules: {number: true, required: true}, editoptions: {defaultValue: '0'}},
                {label: 'Clean room level', name: "cleanRoomLevel", edittype: "select", editoptions: {value: "0:N;10000:10000;1000:1000", defaultValue: 0, dataEvents: cleanRoom_select_event}, width: 100, searchrules: {required: true}, stype: "select", searchoptions: search_string_options, formoptions: {elmsuffix: "確認機種作業環境等級"}},
                {label: '機器工時', name: "machineWorktime", width: 120, searchrules: number_search_rule, searchoptions: search_decimal_options, formoptions: {elmsuffix: addFormulaCheckbox("machineWorktime")}, editrules: {number: true}, editoptions: {defaultValue: '0'}},
                {label: 'ASS_T1', name: "assyToT1", width: 100, searchrules: number_search_rule, searchoptions: search_decimal_options, formoptions: {elmsuffix: addFormulaCheckbox("assyToT1")}, editrules: {number: true}, editoptions: {defaultValue: '0'}},
                {label: 'T2_PACKING', name: "t2ToPacking", width: 100, searchrules: number_search_rule, searchoptions: search_decimal_options, formoptions: {elmsuffix: addFormulaCheckbox("t2ToPacking")}, editrules: {number: true}, editoptions: {defaultValue: '0'}},
                {label: 'Floor', name: "floor.id", hidden: true, edittype: "select", editoptions: {value: selectOptions["floor"]}, width: 100, formatter: selectOptions["floor_func"], searchrules: {required: true}, stype: "select", searchoptions: {value: selectOptions["floor"], sopt: ['eq']}},
                {label: 'Pending', name: "pending.id", edittype: "select", editoptions: {value: selectOptions["pending"], defaultValue: 'N', dataEvents: pending_select_event}, formatter: selectOptions["pending_func"], width: 100, searchrules: number_search_rule, stype: "select", searchoptions: {value: selectOptions["pending"], sopt: ['eq']}},
                {label: 'Pending TIME', name: "pendingTime", width: 100, searchrules: {required: true}, searchoptions: search_decimal_options, editrules: {required: true, number: true}, editoptions: {defaultValue: '0'}, formoptions: required_form_options},
                {label: 'BurnIn', name: "burnIn", edittype: "select", editoptions: {value: "N:N;BI:BI", dataEvents: burnIn_select_event}, width: 100, searchrules: {required: true}, searchoptions: search_string_options},
                {label: '瓦數', name: "biPower", width: 60, searchrules: number_search_rule, searchoptions: search_decimal_options, editrules: {number: true, required: true}, editoptions: {defaultValue: '0'}},
                {label: 'B/I Time', name: "biTime", width: 100, searchrules: number_search_rule, searchoptions: search_decimal_options, editrules: {required: true, number: true}, editoptions: {defaultValue: '0'}, formoptions: required_form_options},
                {label: 'BI_Temperature', name: "biTemperature", width: 120, searchrules: number_search_rule, searchoptions: search_decimal_options, editrules: {required: true, number: true}, editoptions: {defaultValue: '0'}, formoptions: required_form_options},
                {label: 'SPE Owner', name: "userBySpeOwnerId.id", edittype: "select", editoptions: {value: selectOptions["spe_user"]}, formatter: selectOptions["spe_user_func"], width: 100, searchrules: {required: true}, stype: "select", searchoptions: {value: selectOptions["spe_user"], sopt: ['eq']}},
                {label: 'BPE Owner', name: "userByEeOwnerId.id", edittype: "select", editoptions: {value: selectOptions["ee_user"]}, formatter: selectOptions["ee_user_func"], width: 100, searchrules: {required: true}, stype: "select", searchoptions: {value: selectOptions["ee_user"], sopt: ['eq']}},
                {label: 'QC Owner', name: "userByQcOwnerId.id", edittype: "select", editoptions: {value: selectOptions["qc_user"]}, formatter: selectOptions["qc_user_func"], width: 100, searchrules: {required: true}, stype: "select", searchoptions: {value: selectOptions["qc_user"], sopt: ['eq']}},
                {label: 'MPM Owner', name: "userByMpmOwnerId.id", edittype: "select", editoptions: {value: selectOptions["mpm_user"]}, formatter: selectOptions["mpm_user_func"], width: 100, searchrules: {required: true}, stype: "select", searchoptions: {value: selectOptions["mpm_user"], sopt: ['eq']}},
//                {label: '組包SOP', name: "assyPackingSop", width: 100, search: true, searchrules: {required: true}, searchoptions: search_string_options, edittype: "textarea", editoptions: {maxlength: 500}},
//                {label: '測試SOP', name: "testSop", width: 100, search: true, searchrules: {required: true}, searchoptions: search_string_options, edittype: "textarea", editoptions: {maxlength: 500}},
                {label: 'KEYPART_A', name: "keypartA", width: 100, searchrules: number_search_rule, searchoptions: search_decimal_options, editrules: {number: true}, editoptions: {defaultValue: '0'}},
                {label: 'KEYPART_B', name: "keypartB", width: 100, searchrules: number_search_rule, searchoptions: search_decimal_options, editrules: {number: true}, editoptions: {defaultValue: '0'}},
                {label: 'KeyPart取值標籤變量', name: "keypartValueLabel", width: 100, searchrules: {required: true}, searchoptions: search_string_options, editoptions: {placeholder: "組件料號，分號(;)區隔"}},
                {label: '自動帶入MAC數', name: "macTotalQty", width: 100, searchrules: number_search_rule, searchoptions: search_decimal_options, editrules: {integer: true, required: true}, editoptions: {defaultValue: '0'}},
                {label: '確校數量', name: "macPrintedQty", width: 100, searchrules: number_search_rule, searchoptions: search_decimal_options, editrules: {integer: true, required: true}, editoptions: {defaultValue: '0'}},
                {label: 'MAC標籤', name: "labelMac", width: 100, searchrules: date_search_rule, searchoptions: search_string_options},
                {label: 'MAC列印位置', name: "macPrintedLocation", width: 100, searchrules: date_search_rule, searchoptions: search_string_options},
                {label: '標籤列印MAC來源', name: "macPrintedFrom", width: 100, edittype: "select", editoptions: {value: "E:E;K:K"}, searchrules: date_search_rule, searchoptions: search_string_options},
                {label: 'ETL取值標籤變量1', name: "etlVariable1", width: 130, searchrules: date_search_rule, searchoptions: search_string_options},
                {label: 'ETL取值標籤變量1(附加屬性值)', name: "etlVariable1Aff", width: 130, searchrules: date_search_rule, searchoptions: search_string_options},
                {label: 'ETL取值標籤變量2', name: "etlVariable2", width: 130, searchrules: date_search_rule, searchoptions: search_string_options},
                {label: 'ETL取值標籤變量2(附加屬性值)', name: "etlVariable2Aff", width: 130, searchrules: date_search_rule, searchoptions: search_string_options},
//                {label: 'ETL取值標籤變量3', name: "etlVariable3", width: 130, searchrules: date_search_rule, searchoptions: search_string_options},
//                {label: 'ETL取值標籤變量3(附加屬性值)', name: "etlVariable3Aff", width: 130, searchrules: date_search_rule, searchoptions: search_string_options},
                {label: 'PRE-ASSY', name: "preAssy.id", edittype: "select", editoptions: {value: selectOptions["preAssy"], dataEvents: preAssy_select_event, defaultValue: preAssy_default_value}, formatter: selectOptions["preAssy_func"], width: 100, searchrules: {required: true}, stype: "select", searchoptions: {value: selectOptions["preAssy"], sopt: ['eq']}},
                {label: 'BAB_FLOW', name: "flowByBabFlowId.id", edittype: "select", editoptions: {value: selectOptions["bab_flow"], dataEvents: babFlow_select_event, defaultValue: babFlow_default_value}, formatter: selectOptions["bab_flow_func"], cellattr: hideEmptyBabFlow, width: 100, searchrules: {required: true}, stype: "select", searchoptions: {value: selectOptions["bab_flow"], sopt: ['eq']}},
                {label: 'TEST_FLOW', name: "flowByTestFlowId.id", edittype: "select", editoptions: {value: selectOptions["test_flow"], dataEvents: testFlow_select_event, defaultValue: testFlow_default_value}, formatter: selectOptions["test_flow_func"], width: 100, searchrules: {required: true}, stype: "select", searchoptions: {value: selectOptions["test_flow"], sopt: ['eq']}},
                {label: 'PACKING_FLOW', name: "flowByPackingFlowId.id", edittype: "select", editoptions: {value: selectOptions["pkg_flow"], dataEvents: pkgFlow_select_event, defaultValue: pkgFlow_default_value}, formatter: selectOptions["pkg_flow_func"], width: 140, searchrules: {required: true}, stype: "select", searchoptions: {value: selectOptions["pkg_flow"], sopt: ['eq']}},
                {label: 'PART-LINK', name: "partLink", edittype: "select", editoptions: {value: "Y:Y;N:N", defaultValue: 'N'}, width: 100, searchrules: {required: true}, searchoptions: search_string_options},
                {label: 'Remark', name: "remark.id", edittype: "select", editoptions: {value: selectOptions["remark"]}, formatter: selectOptions["remark_func"], width: 100, searchrules: {required: true}, stype: "select", searchoptions: {value: selectOptions["remark"], sopt: ['eq']}},
                {label: 'CE', name: "ce", width: 60, searchrules: number_search_rule, searchoptions: search_string_options, edittype: "select", editoptions: {value: "0:0;1:1"}},
                {label: 'UL', name: "ul", width: 60, searchrules: number_search_rule, searchoptions: search_string_options, edittype: "select", editoptions: {value: "0:0;1:1"}},
                {label: 'ROHS', name: "rohs", width: 60, searchrules: number_search_rule, searchoptions: search_string_options, edittype: "select", editoptions: {value: "0:0;1:1"}},
                {label: 'WEEE', name: "weee", width: 60, searchrules: number_search_rule, searchoptions: search_string_options, edittype: "select", editoptions: {value: "0:0;1:1"}},
                {label: 'Made in Taiwan', name: "madeInTaiwan", width: 120, searchrules: number_search_rule, searchoptions: search_string_options, edittype: "select", editoptions: {value: "0:0;1:1"}},
                {label: 'FCC', name: "fcc", width: 60, searchrules: number_search_rule, searchoptions: search_string_options, edittype: "select", editoptions: {value: "0:0;1:1"}},
                {label: 'EAC', name: "eac", width: 60, searchrules: number_search_rule, searchoptions: search_string_options, edittype: "select", editoptions: {value: "0:0;1:1"}},
                {label: 'KC', name: "kc", width: 60, searchrules: number_search_rule, searchoptions: search_string_options, edittype: "select", editoptions: {value: "0:0;1:1"}},
                {label: 'QR code', name: "qrcode", width: 60, searchrules: number_search_rule, searchoptions: search_string_options, edittype: "select", editoptions: {value: "0:0;1:1"}},
                {label: '包裝單箱數量設定', name: "nsInOneCollectionBox", width: 100, searchrules: number_search_rule, searchoptions: search_decimal_options, editrules: {number: true}, editoptions: {defaultValue: '0'}},
                {label: 'SN是否等於SSN', name: "partNoAttributeMaintain", edittype: "select", editoptions: {value: "N:N;:empty", defaultValue: ''}, width: 120, searchrules: {required: true}, searchoptions: search_string_options},
                {label: '啟用料號屬性', name: "labelInformation", edittype: "select", editoptions: {value: "Y:Y;:empty", defaultValue: ''}, width: 120, searchrules: {required: true}, searchoptions: search_string_options},
                {label: '組裝Check是否收集外部序號', name: "assyCheckSsn", edittype: "select", editoptions: {value: "N:N;Y:Y", defaultValue: 'N'}, width: 100, searchrules: {required: true}, searchoptions: search_string_options},
                {label: '掛卡產生客戶序號', name: "ssnOnTag", edittype: "select", editoptions: {value: "Y:Y;N:N", defaultValue: 'N'}, width: 100, searchrules: {required: true}, searchoptions: search_string_options},
                {label: '客戶序號卡關前綴碼', name: "ssnPrefix", width: 100, searchrules: {required: true}, searchoptions: search_string_options},
                {label: '客戶序號長度設定', name: "ssnLength", width: 100, searchrules: number_search_rule, searchoptions: search_decimal_options, editrules: {integer: true, required: true}, editoptions: {defaultValue: '0'}},
                {label: 'OuterLable標準套版選單', name: "labelOuterId.id", width: 100, edittype: "select", editoptions: {value: selectOptions["outlabel"], defaultValue: '1', dataEvents: labelOuter_events}, formatter: selectOptions["outlabel_func"], searchrules: {required: true}, stype: "select", searchoptions: {value: selectOptions["outlabel"], sopt: ['eq']}},
                {label: 'OuterLable標籤名稱定義', name: "labelOuterCustom", width: 130, searchrules: date_search_rule, searchoptions: search_string_options},
                {label: 'CartonLable標準套版選單', name: "labelCartonId.id", width: 100, edittype: "select", editoptions: {value: selectOptions["cartonlabel"], defaultValue: '1', dataEvents: labelCarton_events}, formatter: selectOptions["cartonlabel_func"], searchrules: {required: true}, stype: "select", searchoptions: {value: selectOptions["cartonlabel"], sopt: ['eq']}},
                {label: 'CartonLable標籤名稱定義', name: "labelCartonCustom", width: 130, searchrules: date_search_rule, searchoptions: search_string_options},
                {label: 'BigCartonLable標籤名稱定義', name: "labelBigCarton", width: 100, searchrules: date_search_rule, searchoptions: search_string_options},
                {label: '2D-標籤變量名稱', name: "label2D", width: 100, searchrules: date_search_rule, searchoptions: search_string_options},
                {label: '客戶序號標籤名稱定義', name: "labelCustomerSn", width: 100, searchrules: date_search_rule, searchoptions: search_string_options},
                {label: 'AssyInput標籤名稱', name: "labelAssyInput", width: 100, searchrules: date_search_rule, searchoptions: search_string_options},
                {label: 'Packing01標籤名稱', name: "labelPacking1", width: 100, searchrules: date_search_rule, searchoptions: search_string_options},
                {label: 'Packing02標籤名稱', name: "labelPacking2", width: 100, searchrules: date_search_rule, searchoptions: search_string_options},
                {label: 'Packing03標籤名稱', name: "labelPacking3", width: 100, searchrules: date_search_rule, searchoptions: search_string_options},
                {label: 'Packing04標籤名稱', name: "labelPacking4", width: 100, searchrules: date_search_rule, searchoptions: search_string_options},
                {label: 'Packing05標籤名稱', name: "labelPacking5", width: 100, searchrules: date_search_rule, searchoptions: search_string_options},
                {label: '標籤變量名稱1', name: "labelVariable1", width: 100, searchrules: date_search_rule, searchoptions: search_string_options},
                {label: '標籤變量名稱1(附加屬性值)', name: "labelVariable1Aff", width: 100, searchrules: date_search_rule, searchoptions: search_string_options},
                {label: '標籤變量名稱2', name: "labelVariable2", width: 100, searchrules: date_search_rule, searchoptions: search_string_options},
                {label: '標籤變量名稱2(附加屬性值)', name: "labelVariable2Aff", width: 100, searchrules: date_search_rule, searchoptions: search_string_options},
                {label: '標籤變量名稱3', name: "labelVariable3", width: 100, searchrules: date_search_rule, searchoptions: search_string_options},
                {label: '標籤變量名稱3(附加屬性值)', name: "labelVariable3Aff", width: 100, searchrules: date_search_rule, searchoptions: search_string_options},
                {label: '標籤變量名稱4', name: "labelVariable4", width: 100, searchrules: date_search_rule, searchoptions: search_string_options},
                {label: '標籤變量名稱4(附加屬性值)', name: "labelVariable4Aff", width: 100, searchrules: date_search_rule, searchoptions: search_string_options},
                {label: '標籤變量名稱5', name: "labelVariable5", width: 100, searchrules: date_search_rule, searchoptions: search_string_options},
                {label: '標籤變量名稱5(附加屬性值)', name: "labelVariable5Aff", width: 100, searchrules: date_search_rule, searchoptions: search_string_options},
//                {label: '標籤變量名稱6', name: "labelVariable6", width: 100, searchrules: date_search_rule, searchoptions: search_string_options},
//                {label: '標籤變量名稱6(附加屬性值)', name: "labelVariable6Aff", width: 100, searchrules: date_search_rule, searchoptions: search_string_options},
//                {label: '標籤變量名稱7', name: "labelVariable7", width: 100, searchrules: date_search_rule, searchoptions: search_string_options},
//                {label: '標籤變量名稱7(附加屬性值)', name: "labelVariable7Aff", width: 100, searchrules: date_search_rule, searchoptions: search_string_options},
//                {label: '標籤變量名稱8', name: "labelVariable8", width: 100, searchrules: date_search_rule, searchoptions: search_string_options},
//                {label: '標籤變量名稱8(附加屬性值)', name: "labelVariable8Aff", width: 100, searchrules: date_search_rule, searchoptions: search_string_options},
//                {label: '標籤變量名稱9', name: "labelVariable9", width: 100, searchrules: date_search_rule, searchoptions: search_string_options},
//                {label: '標籤變量名稱9(附加屬性值)', name: "labelVariable9Aff", width: 100, searchrules: date_search_rule, searchoptions: search_string_options},
//                {label: '標籤變量名稱10', name: "labelVariable10", width: 100, searchrules: date_search_rule, searchoptions: search_string_options},
//                {label: '標籤變量名稱10(附加屬性值)', name: "labelVariable10Aff", width: 100, searchrules: date_search_rule, searchoptions: search_string_options},
//                {label: '標籤變量名稱11', name: "labelVariable11", width: 100, edittype: "select", editoptions: {value: "empty:empty;COO:COO", defaultValue: 'empty'}, searchrules: {required: true}, searchoptions: search_string_options},
//                {label: '標籤變量名稱11(附加屬性值)', name: "labelVariable11AffId.id", width: 100, edittype: "select", editoptions: {value: selectOptions["11Aff_labelVariable"], defaultValue: labelVariable11AffId_default_value, dataEvents: labelVariable11Aff_events}, formatter: selectOptions["11Aff_labelVariable_func"], searchrules: {required: true}, stype: "select", searchoptions: {value: selectOptions["11Aff_labelVariable"], sopt: ['eq']}},
//                {label: '標籤變量名稱12', name: "labelVariable12", width: 100, edittype: "select", editoptions: {value: "empty:empty;COO_2D:COO_2D", defaultValue: 'empty'}, searchrules: {required: true}, searchoptions: search_string_options},
//                {label: '標籤變量名稱12(附加屬性值)', name: "labelVariable12AffId.id", width: 100, edittype: "select", editoptions: {value: selectOptions["12Aff_labelVariable"], defaultValue: labelVariable12AffId_default_value}, formatter: selectOptions["12Aff_labelVariable_func"], searchrules: {required: true}, stype: "select", searchoptions: {value: selectOptions["12Aff_labelVariable"], sopt: ['eq']}},
                {label: '禮盒總重量(含配件)(kg)', name: "weight", width: 100, searchrules: number_search_rule, searchoptions: search_decimal_options, editrules: {number: true, required: true}, editoptions: {defaultValue: '0'}},
                {label: '禮盒總重量(附加屬性質)', name: "weightAff", width: 100, searchrules: number_search_rule, searchoptions: search_decimal_options, editrules: {number: true, required: true}, editoptions: {defaultValue: '0.05'}},
                {label: '整箱總重量誤差值(kg)', name: "tolerance", width: 100, searchrules: number_search_rule, searchoptions: search_decimal_options, editrules: {number: true, required: true}, editoptions: {defaultValue: '0'}},
                {label: '專案機種出貨棧板需求', name: "shippingPallet", edittype: "select", editoptions: {value: " :empty;Y:Y", defaultValue: ' '}, width: 100, searchrules: {required: true}, searchoptions: search_string_options},
                {label: 'A膠溶劑量', name: "materialVolumeA", width: 100, searchrules: number_search_rule, searchoptions: search_decimal_options, editrules: {number: true, required: true}, editoptions: {defaultValue: '0'}},
                {label: 'B膠溶劑量', name: "materialVolumeB", width: 100, searchrules: number_search_rule, searchoptions: search_decimal_options, editrules: {number: true, required: true}, editoptions: {defaultValue: '0'}},
                {label: '前置工時', name: "assyLeadTime", width: 80, searchrules: number_search_rule, searchoptions: search_decimal_options, editrules: {number: true}, formoptions: {elmsuffix: addFormulaCheckbox("assyLeadTime")}, editoptions: {defaultValue: '0'}},
                {label: '測試工時', name: "test", width: 80, searchrules: number_search_rule, searchoptions: search_decimal_options, editrules: {number: true}, formoptions: {elmsuffix: addFormulaCheckbox("test")}, editoptions: {defaultValue: '0'}},
                {label: 'Create_Date', width: 200, name: "createDate", index: "createDate", formatter: 'date', formatoptions: {srcformat: 'Y-m-d H:i:s A', newformat: 'Y-m-d H:i:s A'}, stype: 'text', searchrules: date_search_rule, searchoptions: search_date_options, align: 'center'},
                {label: 'Modified_Date', width: 200, name: "modifiedDate", index: "modifiedDate", formatter: 'date', formatoptions: {srcformat: 'Y-m-d H:i:s A', newformat: 'Y-m-d H:i:s A'}, stype: 'text', searchrules: date_search_rule, searchoptions: search_date_options, align: 'center'},
                {label: '自動化人機協作', name: "cobots", width: 60, editable: true, hidden: false, formatter: cobotsFormatter, editrules: {edithidden: true, required: false}, edittype: "select",
                    editoptions: {
                        multiple: true, value: selectOptions["cobots"],
                        dataInit: function (elem) {
                            $(elem).multiSelect({
                                selectableHeader: "<div class='custom-header'>可選欄位</div>",
                                selectionHeader: "<div class='custom-header'>已選欄位</div>"
                            });
                        }
                    },
                    search: false
                },
                {label: 'TP工時', name: "tpWorktime", width: 120, searchrules: number_search_rule, searchoptions: search_decimal_options, editrules: {number: true}, editoptions: {defaultValue: '0'}},
                {label: 'splitFlag', name: "splitFlag", width: 60, search: false, hidden: true, editrules: {number: true, required: true}, editoptions: {defaultValue: '1'}}
            ],
            rowNum: 20,
            rowList: [20, 100, 500],
            pager: '#pager',
            viewrecords: true,
            autowidth: true,
            shrinkToFit: false,
            hidegrid: true,
            stringResult: true,
            gridview: true,
            loadui: "block",
            jsonReader: {
                root: "rows",
                page: "page",
                total: "total",
                records: "records",
                repeatitems: false
            },
            navOptions: {reloadGridOptions: {fromServer: true}},
            caption: "工時大表",
            height: 450,
            sortname: 'id', sortorder: 'desc',
            onSelectRow: function (rowid) {
                scrollPosition = grid.closest(".ui-jqgrid-bdiv").scrollTop();
            },
            gridComplete: function () {
                grid.closest(".ui-jqgrid-bdiv").scrollTop(scrollPosition);
                if (isUpdatable || isFullTableControllable) {
                    getGridRevision();
                }
                registerEndsWithIfIe();
            },
            error: function (xhr, ajaxOptions, thrownError) {
                alert("Ajax Error occurred\n"
                        + "\nstatus is: " + xhr.status
                        + "\nthrownError is: " + thrownError
                        + "\najaxOptions is: " + ajaxOptions
                        );
            }
        });
        grid.jqGrid('setGroupHeaders', {
            useColSpanStyle: true,
            groupHeaders: [
                {startColumnName: 'seal', numberOfColumns: 2, titleText: '<em>Seal</em>'},
                {startColumnName: 'opticalBonding', numberOfColumns: 3, titleText: '<em>Optical bonding</em>'},
                {startColumnName: 'arFilmAttachment', numberOfColumns: 3, titleText: '<em>Assembly</em>'},
                {startColumnName: 'macTotalQty', numberOfColumns: 9, titleText: '<em>MAC</em>'},
                {startColumnName: 'ce', numberOfColumns: 9, titleText: '<em>外箱Label產品資訊 (1：要印   0：不印)</em>'},
                {startColumnName: 'nsInOneCollectionBox', numberOfColumns: 1, titleText: '<em>N合1集合箱</em>'},
                {startColumnName: 'partNoAttributeMaintain', numberOfColumns: 29, titleText: '<em>料號屬性值維護</em>'},
//                {startColumnName: 'labelInformation', numberOfColumns: 1, titleText: '<em>標籤</em>'},
                {startColumnName: 'materialVolumeA', numberOfColumns: 2, titleText: '<em>A/B material volume(c.c.)</em>'},
                {startColumnName: 'assyLeadTime', numberOfColumns: 2, titleText: '<em>組裝效率</em>'},
                {startColumnName: 'weight', numberOfColumns: 3, titleText: '<em>包裝重量</em>'}
            ]
        });
        grid.jqGrid('navGrid', '#pager',
                {edit: isUpdatable || isFullTableControllable, add: isFullTableControllable, del: isFullTableControllable, search: true},
                {
                    url: '<c:url value="/Worktime/update" />',
                    dataheight: 350,
                    width: 450,
                    closeAfterEdit: closed_after_edit,
                    reloadAfterSubmit: true,
                    errorTextFormat: errorTextFormatF,
                    beforeSubmit: before_edit,
                    beforeShowForm: function (form) {
                        setTimeout(function () {
                            // do here all what you need (like alert('yey');)
                            $("#flowByBabFlowId\\.id, #flowByTestFlowId\\.id, #flowByPackingFlowId\\.id, #preAssy\\.id").trigger("change");
                            $("#businessGroup\\.id").trigger("change");
                            $("#cleanRoomLevel").trigger("change");
                            settingFormulaCheckbox();
                            settingLevelCheckbox();
                        }, 50);
                        greyout(form);
                    },
                    afterShowForm: function (form) {
                        modelNameFormat();
                        checkRevision(form);
                    },
                    afterclickPgButtons: function (whichbutton, formid, rowid) {
                        $("#flowByBabFlowId\\.id").trigger("change");
                    },
                    afterSubmit: showServerModifyMessage,
                    recreateForm: true,
                    closeOnEscape: true,
                    zIndex: 9999,
                    cols: 20,
                    viewPagerButtons: false,
                    bottominfo: "Fields marked with (*) are required.<br/>勾選套入公式的欄位將會被重新計算."
                },
                {
                    url: '<c:url value="/Worktime/create" />',
                    dataheight: 350,
                    width: 450,
                    closeAfterAdd: closed_after_add,
                    reloadAfterSubmit: true,
                    errorTextFormat: errorTextFormatF,
                    afterclickPgButtons: clearCheckErrorIcon,
                    beforeSubmit: before_add,
                    beforeShowForm: function (form) {
                        setTimeout(function () {
                            // do here all what you need (like alert('yey');)
                            $("#flowByBabFlowId\\.id, #flowByTestFlowId\\.id, #flowByPackingFlowId\\.id, #preAssy\\.id").trigger("change");
                            $("#businessGroup\\.id").trigger("change");
                            $("#cleanRoomLevel").trigger("change");
                        }, 50);
                        greyout(form);
                    },
                    afterShowForm: function (form) {
                        modelNameFormat();
                        checkRevision(form);
                    },
                    afterSubmit: showServerModifyMessage,
                    recreateForm: true,
                    closeOnEscape: true,
                    zIndex: 9999,
                    bottominfo: "Fields marked with (*) are required.<br/>勾選套入公式的欄位將會被重新計算."
                },
                {
                    url: '<c:url value="/Worktime/delete" />',
                    zIndex: 9999,
                    reloadAfterSubmit: true,
                    afterSubmit: showServerModifyMessage
                },
                {
                    zIndex: 9999,
                    closeAfterSearch: closed_after_search,
                    reloadAfterSubmit: true
                }
        );

        //Button at grid foot.

        if (columnEditableInsetting) {
            grid.navButtonAdd('#pager', {
                caption: "Show / Hide",
                buttonicon: "ui-icon-shuffle",
                onClickButton: function () {
                    if (editableColumns == null || readonlyColumns == null || readonlyColumns.length == 0 || editableColumns.length == 0) {
                        return false;
                    }
                    toggle_value = !toggle_value;
                    grid.jqGrid(toggle_value ? 'hideCol' : 'showCol', readonlyColumns)
                            .jqGrid('destroyFrozenColumns')
                            .jqGrid('setFrozenColumns');
                },
                position: "last"
            });
        }

        if (${!isGuest}) {
            grid.navButtonAdd('#pager', {
                caption: "Export to Excel",
                buttonicon: "ui-icon-disk",
                id: "excelDownload1",
                onClickButton: function () {
                    var button = $("#excelDownload1");
                    excelDownload(button, "<c:url value="/WorktimeDownload/excel2" />");
                    return false;
                },
                position: "last"
            });

            grid.navButtonAdd('#pager', {
                caption: "Export to Excel(PMC)",
                buttonicon: "ui-icon-disk",
                id: "excelDownload3",
                onClickButton: function () {
                    var button = $("#excelDownload3");
                    excelDownload(button, "<c:url value="/WorktimeDownload/excel3" />");
                    return false;
                },
                position: "last"
            });

        }

        //有可編輯column的人再來分可編輯欄位
        //為0直接hide CRUD的按鈕
        if (columnEditableInsetting) {
            checkAndSetEditableAndReadOnlyField();
        }

        grid.jqGrid('setFrozenColumns');
        grid.jqGrid("showHideColumnMenu");
        $(window).bind('resize', function () {
            setTimeout(function () {
                grid.jqGrid("setGridWidth", $('#worktime-content').width());
            }, 1000);
        }).trigger('resize');

        function excelDownload(buttonId, url) {
            var button = $(buttonId);
            button.addClass('ui-state-disabled');
            $.fileDownload(url, {
                preparingMessageHtml: "We are preparing your report, please wait...",
                failMessageHtml: "There was a problem generating your report, please try again.",
                data: grid.getGridParam("postData"),
                successCallback: function (url) {
                    button.removeClass('ui-state-disabled');
                },
                failCallback: function (html, url) {
                    button.removeClass('ui-state-disabled');
                }
            });
        }

        function getColumn() {
            var result;
            $.ajax({
                type: "GET",
                url: "<c:url value="/WorktimeColumnGroup/byUnit" />",
                dataType: "json",
                async: false,
                success: function (response) {
                    if (response != null) {
                        var columnNameString = response.columnName;
                        result = columnNameString == null ? [] : columnNameString.split(",");
                    } else {
                        result = [];
                    }
                },
                error: function (xhr, ajaxOptions, thrownError) {
                    console.log(xhr.responseText);
                }
            });
            return result;
        }

        function checkAndSetEditableAndReadOnlyField() {
            var columns = grid.jqGrid('getGridParam', 'colModel');
            var columnNames = [];
            for (var i = 0; i < columns.length; i++) {
                var obj = columns[i];
                columnNames[i] = obj.name;
            }

            //Remove not change column
            columnNames = $.grep(columnNames, function (value) {
                return $.inArray(value, do_not_change_columns) == -1;
            });

            //Separate readyonly column and editable column
            editableColumns = modifyColumns.length == 1 && modifyColumns[0] == -1 ? columnNames : modifyColumns;
            readonlyColumns = $(columnNames).not(editableColumns).get();

            for (var i = 0; i < editableColumns.length; i++) {
                var editableColumn = editableColumns[i];
                grid.setColProp(editableColumn, {editable: true});
            }

            for (var i = 0; i < readonlyColumns.length; i++) {
                var readonlyColumn = readonlyColumns[i];
                grid.setColProp(readonlyColumn, {editable: true, editoptions: {readonly: 'readonly', disabled: true}});
            }
        }

        function addFormulaCheckbox(fieldName) {
            var str = "<input type='checkbox' id='f_" +
                    fieldName + "' name='f_" + fieldName +
                    "' class='ui-checkbox' checked/><label for='f_" + fieldName + "'>套入公式</label>";
            return str;
        }

        function getFormulaCheckboxField() {
            var formulaCheckboxField = {};
            for (var i = 0; i < formulaColumn.length; i++) {
                var columnName = formulaColumn[i];
                var fieldName = "worktimeFormulaSettings[0]." + columnName;
                formulaCheckboxField[fieldName] = $("#f_" + columnName).is(":checked") ? 1 : 0;
            }
            return formulaCheckboxField;
        }

        function getSelectedRowId() {
            return grid.jqGrid('getGridParam', 'selrow');
        }

        function settingFormulaCheckbox() {
            var rowId = getSelectedRowId();
            if (rowId == null || rowId == "") {
                return false;
            }
            $.ajax({
                type: "GET",
                url: "<c:url value="/WorktimeFormulaSetting/find/" />" + rowId,
                dataType: "json",
                success: function (response) {
                    var setting = response;
                    for (var i = 0; i < formulaColumn.length; i++) {
                        var columnName = formulaColumn[i];
                        $("#f_" + columnName).prop("checked", setting[columnName] === 1);
                    }
                    selected_row_formula_id = setting.id;
                },
                error: function (xhr, ajaxOptions, thrownError) {
                    closeEditDialogWhenError("設定Formula時發生錯誤，請稍後再試");
                    console.log(xhr.responseText);
                }
            });
        }

        function addLevelCheckbox(fieldName) {
            var str = "<input type='checkbox' id='l_" + fieldName +
                    "' name='l_" + fieldName + "' class='ui-checkbox level-checkbox'/>" +
                    "<label for='l_" + fieldName + "' class='level-checkbox-label'>套入1k級</label>";
            return str;
        }

        function getLevelCheckboxField() {
            var levelCheckboxField = {};
            for (var i = 0; i < levelColumn.length; i++) {
                var columnName = levelColumn[i];
                var fieldName = "worktimeLevelSettings[0]." + columnName;
                levelCheckboxField[fieldName] = $("#l_" + columnName).is(":checked") ? 1 : 0;
            }
            return levelCheckboxField;
        }

        function settingLevelCheckbox() {
            var rowId = getSelectedRowId();
            if (rowId == null || rowId == "") {
                return false;
            }
            $.ajax({
                type: "GET",
                url: "<c:url value="/WorktimeLevelSetting/find/" />" + rowId,
                dataType: "json",
                success: function (response) { //if response !== null, go error: function
                    var setting = response;
                    for (var i = 0; i < levelColumn.length; i++) {
                        var columnName = levelColumn[i];
                        $("#l_" + columnName).prop("checked", setting[columnName] === 1);
                    }
                    selected_row_level_id = setting.id;
                },
                error: function (xhr, ajaxOptions, thrownError) {
                    closeEditDialogWhenError("設定Level時發生錯誤，請稍後再試");
                    console.log(xhr.responseText);
                }
            });
        }

        function getRowRevision() {
            var result;
            var rowId = getSelectedRowId();
            $.ajax({
                type: "GET",
                url: "<c:url value="/Audit/findLastRevision" />",
                data: {
                    id: rowId
                },
                dataType: "json",
                async: false,
                success: function (response) {
                    result = response;
                },
                error: function (xhr, ajaxOptions, thrownError) {
                    closeEditDialogWhenError("查詢欄位版本時發生錯誤，請稍後再試");
                    console.log(xhr.responseText);
                }
            });
            return result;
        }

        function closeEditDialogWhenError(error_message) {
            alert(error_message);
            $("#TblGrid_list_2").find("#cData").trigger("click");
        }

        function checkFlowIsValid(postdata, formid) {
            var preAssyOptions = selectOptions["preAssy_options"],
                    babOptions = selectOptions["bab_flow_options"],
                    testOptions = selectOptions["test_flow_options"],
                    pkgOptions = selectOptions["pkg_flow_options"];
            var preAssyName = preAssyOptions.get(parseInt(postdata["preAssy.id"])),
                    babFlowName = babOptions.get(parseInt(postdata["flowByBabFlowId.id"])),
                    testFlowName = testOptions.get(parseInt(postdata["flowByTestFlowId.id"])),
                    pkgFlowName = pkgOptions.get(parseInt(postdata["flowByPackingFlowId.id"]));
            var preAssyCheckMessage = flowCheck("PRE-ASSY", preAssyName, postdata, formid);
            var babCheckMessage = flowCheck("BAB", babFlowName, postdata, formid);
            var testCheckMessage = flowCheck("TEST", testFlowName, postdata, formid);
            var pkgCheckMessage = flowCheck("PKG", pkgFlowName, postdata, formid);

            var firstCheckResult = babCheckMessage.concat(testCheckMessage).concat(pkgCheckMessage).concat(preAssyCheckMessage);

            var secondCheckResult = fieldCheck(formid, postdata, preAssyName, babFlowName, testFlowName, pkgFlowName);
            var totalAlert = firstCheckResult.concat(secondCheckResult);

            return totalAlert;
        }

        function getGridRevision() {
            table_current_revision = getRowRevision();
        }
    });
</script>
<div id="worktime-content">
    <div class="form-inline">
        <h5 class="form-control">Your permission is: 
            <b class="permission-hint">
                R
                <c:if test="${isAdmin || isOper || isAuthor || isContributor}">
                    W
                </c:if>
            </b>
        </h5>
        <c:if test="${isAdmin || isAuthor || isContributor}">
            <h5 style="color:red" class="form-control">
                ※料號負責人、途程、料號屬性質在該欄位有更動時會上傳至MES，請務必確認資料是否正確
            </h5>
        </c:if>
    </div>
    <table id="list"></table> 
    <div id="pager"></div>

    <c:if test="${isAdmin || isAuthor || isContributor}">
        <hr />
        <jsp:include page="pressureCooker.jsp" />
    </c:if>
</div>