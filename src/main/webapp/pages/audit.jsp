<%-- 
    Document   : audit
    Created on : 2017/4/25, 下午 02:58:21
    Author     : Wei.Cheng
--%>

<%@page contentType="text/html" pageEncoding="UTF-8"%>
<%@ taglib prefix="c" uri="http://java.sun.com/jsp/jstl/core" %>
<style>
    .highLight{
        background-color: yellow;
    }
</style>
<link href="<c:url value="/webjars/free-jqgrid/4.15.5/plugins/css/ui.multiselect.min.css" />" rel="stylesheet">
<script src="<c:url value="/js/jqgrid-custom-select-option-reader.js" />"></script>
<script src="<c:url value="/js/moment.js" />"></script>
<script src="<c:url value="/webjars/free-jqgrid/4.15.5/plugins/min/ui.multiselect.js" />"></script>
<script>
    $(function () {
        var grid = $("#list");
        var isGridInitialized = false;
        var today = moment().toDate();
        var yesterday = moment().add(-1, 'days').toDate();
        var lastsel;
        $("#sD").datepicker({dateFormat: 'yy-mm-dd', defaultDate: yesterday}).datepicker("setDate", yesterday);
        $("#eD").datepicker({dateFormat: 'yy-mm-dd', defaultDate: today}).datepicker("setDate", today);
        setSelectOptions({
            rootUrl: "<c:url value="/" />",
            columnInfo: [
                {name: "businessGroup", isNullable: false},
                {name: "workCenter", isNullable: false},
                {name: "user", nameprefix: "spe_", isNullable: false, dataToServer: "SPE"},
                {name: "user", nameprefix: "ee_", isNullable: false, dataToServer: "EE"},
                {name: "user", nameprefix: "qc_", isNullable: false, dataToServer: "QC"},
                {name: "user", nameprefix: "mpm_", isNullable: true, dataToServer: "MPM"},
                {name: "type", isNullable: false},
                {name: "flow", nameprefix: "bab_", isNullable: false, dataToServer: "1"},
                {name: "flow", nameprefix: "test_", isNullable: true, dataToServer: "3"},
                {name: "flow", nameprefix: "pkg_", isNullable: true, dataToServer: "2"},
                {name: "preAssy", isNullable: true},
                {name: "pending", isNullable: false},
                {name: "remark", isNullable: false}
            ]
        });
        $("#send").click(function () {
            var id = $("#id").val();
            var modelName = $("#modelName").val();
            var version = $("#version").val();
            var startDate = $("#sD").val();
            var endDate = $("#eD").val();
            if (!isGridInitialized) {
                getEditRecord(id, modelName, version, startDate, endDate); //init the table
                isGridInitialized = true;
            } else {
                grid.jqGrid('clearGridData');
                grid.jqGrid('setGridParam', {url: '<c:url value="/Audit/find" />', postData: {id: id, modelName: modelName, version: version, startDate: startDate, endDate: endDate}});
                grid.setGridParam({grouping: false});
                grid.trigger('reloadGrid');
            }
        });
        function timestampFormat(cellvalue, options, rowObject) {
            var t = moment(cellvalue);
            return t.format('YYYY-MM-DD H:mm:ss');
        }

        function getEditRecord(id, modelName, version, startDate, endDate) {
            grid.jqGrid({
                url: '<c:url value="/Audit/find" />',
                postData: {
                    id: id,
                    modelName: modelName,
                    version: version,
                    startDate: startDate,
                    endDate: endDate
                },
                datatype: 'json',
                mtype: 'GET',
                autoencode: true,
                colModel: [
                    {label: 'CPK', name: '0.cpk', width: 60, key: true, frozen: true, hidden: true, search: false, sortable: false},
                    {label: 'revtstmp', name: "REVTSTMP", jsonmap: "1.revtstmp", width: 120, frozen: true, hidden: false, search: false, formatter: timestampFormat},
                    {label: 'REV', name: "REV", jsonmap: "1.rev", width: 60, frozen: true, hidden: true, search: false},
                    {label: 'username', name: "username", jsonmap: "1.username", width: 60, frozen: true, hidden: false, search: false},
                    {label: 'REVTYPE', name: "REVTYPE", jsonmap: "2", width: 60, frozen: true, hidden: false, search: false},
                    {label: 'id', name: "id", jsonmap: "0.id", width: 60, frozen: true, hidden: false, search: false},
                    {label: 'Model', name: "modelName", jsonmap: "0.modelName", frozen: true, searchrules: {required: true}, searchoptions: search_string_options, formoptions: required_form_options},
                    {label: 'TYPE', name: "type_id", jsonmap: "0.type.id", formatter: selectOptions["type_func"], width: 100, searchrules: {required: true}, searchoptions: search_string_options},
                    {label: 'BU', name: "businessGroup_id", jsonmap: "0.businessGroup.id", formatter: selectOptions["businessGroup_func"], width: 100, searchrules: {required: true}, searchoptions: search_string_options},
                    {label: 'Work Center', name: "workCenter_id", jsonmap: "0.workCenter.id", formatter: selectOptions["workCenter_func"], width: 100, searchrules: {required: true}, searchoptions: search_string_options},
                    {label: '機器工時', name: "machineWorktime", jsonmap: "0.machineWorktime", width: 120, searchrules: number_search_rule, searchoptions: search_decimal_options},
                    {label: 'ProductionWT', name: "productionWt", jsonmap: "0.productionWt", width: 120, searchrules: number_search_rule, searchoptions: search_decimal_options},
                    {label: 'Setup Time', name: "setupTime", jsonmap: "0.setupTime", width: 100, searchrules: number_search_rule, searchoptions: search_decimal_options},
                    {label: 'preAssy(PI)', name: "pi", jsonmap: "0.pi", width: 100, searchrules: number_search_rule, searchoptions: search_decimal_options},
                    {label: 'SL', name: "seal", jsonmap: "0.seal", width: 60, searchrules: number_search_rule, searchoptions: search_decimal_options},
                    {label: 'SL1', name: "seal1", jsonmap: "0.seal1", width: 60, searchrules: number_search_rule, searchoptions: search_decimal_options},
                    {label: 'OB', name: "opticalBonding", jsonmap: "0.opticalBonding", width: 60, searchrules: number_search_rule, searchoptions: search_decimal_options},
                    {label: 'OB1', name: "opticalBonding1", jsonmap: "0.opticalBonding1", width: 60, searchrules: number_search_rule, searchoptions: search_decimal_options},
                    {label: 'OB2', name: "opticalBonding2", jsonmap: "0.opticalBonding2", width: 60, searchrules: number_search_rule, searchoptions: search_decimal_options},
                    {label: '壓力鍋', name: "pressureCooker", jsonmap: "0.pressureCooker", width: 100, searchrules: number_search_rule, searchoptions: search_decimal_options},
                    {label: '壓力鍋Cost', name: "pressureCookerCost", jsonmap: "0.pressureCookerCost", width: 100, searchrules: number_search_rule, searchoptions: search_decimal_options},
                    {label: '高亮HB', name: "highBright", jsonmap: "0.highBright", width: 100, searchrules: number_search_rule, searchoptions: search_decimal_options},
                    {label: 'AR film attachment', name: "arFilmAttachment", jsonmap: "0.arFilmAttachment", width: 120, searchrules: number_search_rule, searchoptions: search_decimal_options},
                    {label: 'CleanPanel', name: "cleanPanel", jsonmap: "0.cleanPanel", width: 100, searchrules: number_search_rule, searchoptions: search_decimal_options},
                    {label: '組裝', name: "assy", jsonmap: "0.assy", width: 100, searchrules: number_search_rule, searchoptions: search_decimal_options},
                    {label: '封/貼前框ASSY1', name: "bondedSealingFrame", jsonmap: "0.bondedSealingFrame", width: 100, searchrules: number_search_rule, searchoptions: search_decimal_options},
                    {label: 'ASSY2', name: "assy2", jsonmap: "0.assy2", width: 100, searchrules: number_search_rule, searchoptions: search_decimal_options},
                    {label: 'T1', name: "t1", jsonmap: "0.t1", width: 60, searchrules: number_search_rule, searchoptions: search_decimal_options},
                    {label: 'T2', name: "t2", jsonmap: "0.t2", width: 60, searchrules: number_search_rule, searchoptions: search_decimal_options},
                    {label: 'T3', name: "t3", jsonmap: "0.t3", width: 60, searchrules: number_search_rule, searchoptions: search_decimal_options},
                    {label: 'Packing', name: "packing", jsonmap: "0.packing", width: 100, searchrules: number_search_rule, searchoptions: search_decimal_options},
                    {label: 'Up_BI_RI', name: "upBiRi", jsonmap: "0.upBiRi", width: 100, searchrules: number_search_rule, searchoptions: search_decimal_options},
                    {label: 'Down_BI_RI', name: "downBiRi", jsonmap: "0.downBiRi", width: 100, searchrules: number_search_rule, searchoptions: search_decimal_options},
                    {label: 'BI Cost', name: "biCost", jsonmap: "0.biCost", width: 100, searchrules: number_search_rule, searchoptions: search_decimal_options},
                    {label: 'Clean room level', name: "cleanRoomLevel", jsonmap: "0.cleanRoomLevel", width: 100, searchrules: number_search_rule, searchoptions: search_decimal_options},
                    {label: 'ASS_T1', name: "assyToT1", jsonmap: "0.assyToT1", width: 100, searchrules: number_search_rule, searchoptions: search_decimal_options},
                    {label: 'T2_PACKING', name: "t2ToPacking", jsonmap: "0.t2ToPacking", width: 100, searchrules: number_search_rule, searchoptions: search_decimal_options},
                    {label: 'Pending', name: "pending_id", jsonmap: "0.pending.id", formatter: selectOptions["pending_func"], width: 100, searchrules: number_search_rule, searchoptions: search_decimal_options},
                    {label: 'Pending TIME', name: "pendingTime", jsonmap: "0.pendingTime", width: 100, searchrules: {required: true}, searchoptions: search_decimal_options, formoptions: required_form_options},
                    {label: 'BurnIn', name: "burnIn", jsonmap: "0.burnIn", width: 100, searchrules: {required: true}, searchoptions: search_string_options},
                    {label: '瓦數', name: "biPower", jsonmap: "0.biPower", width: 100, searchrules: number_search_rule, searchoptions: search_decimal_options, formoptions: required_form_options},
                    {label: 'B/I Time', name: "biTime", jsonmap: "0.biTime", width: 100, searchrules: number_search_rule, searchoptions: search_decimal_options, formoptions: required_form_options},
                    {label: 'BI_Temperature', name: "biTemperature", jsonmap: "0.biTemperature", width: 120, searchrules: number_search_rule, searchoptions: search_decimal_options, formoptions: required_form_options},
                    {label: 'SPE Owner', name: "userBySpeOwnerId_id", jsonmap: "0.userBySpeOwnerId.id", formatter: selectOptions["spe_user_func"], width: 100, searchrules: {required: true}, searchoptions: search_string_options},
                    {label: 'EE Owner', name: "userByEeOwnerId_id", jsonmap: "0.userByEeOwnerId.id", formatter: selectOptions["ee_user_func"], width: 100, searchrules: {required: true}, searchoptions: search_string_options},
                    {label: 'QC Owner', name: "userByQcOwnerId_id", jsonmap: "0.userByQcOwnerId.id", formatter: selectOptions["qc_user_func"], width: 100, searchrules: {required: true}, searchoptions: search_string_options},
                    {label: 'MPM Owner', name: "userByMpmOwnerId_id", jsonmap: "0.userByMpmOwnerId.id", formatter: selectOptions["mpm_user_func"], width: 100, searchrules: {required: true}, searchoptions: search_string_options},
//                    {label: '組包SOP', name: "assyPackingSop", jsonmap: "0.assyPackingSop", width: 100, searchrules: {required: true}, searchoptions: search_string_options, edittype: "textarea", editoptions: {maxlength: 500}},
//                    {label: '測試SOP', name: "testSop", jsonmap: "0.testSop", width: 100, searchrules: {required: true}, searchoptions: search_string_options, edittype: "textarea", editoptions: {maxlength: 500}},
                    {label: 'KEYPART_A', name: "keypartA", jsonmap: "0.keypartA", width: 100, searchrules: number_search_rule, searchoptions: search_decimal_options},
                    {label: 'KEYPART_B', name: "keypartB", jsonmap: "0.keypartB", width: 100, searchrules: number_search_rule, searchoptions: search_decimal_options},
                    {label: 'KeyPart取值標籤變量', name: "keypartValueLabel", jsonmap: "0.keypartValueLabel", width: 100, searchrules: number_search_rule, searchoptions: search_decimal_options},
                    {label: 'Total Qty', name: "macTotalQty", jsonmap: "0.macTotalQty", width: 100, searchrules: number_search_rule, searchoptions: search_decimal_options},
                    {label: 'Printed Qty', name: "macPrintedQty", jsonmap: "0.macPrintedQty", width: 100, searchrules: number_search_rule, searchoptions: search_decimal_options},
                    {label: 'MAC標籤', name: "labelMac", jsonmap: "0.labelMac", width: 100, searchrules: date_search_rule, searchoptions: search_string_options},
                    {label: 'MAC列印位置', name: "macPrintedLocation", jsonmap: "0.macPrintedLocation", width: 100, searchrules: date_search_rule, searchoptions: search_string_options},
                    {label: '標籤列印MAC來源', name: "macPrintedFrom", jsonmap: "0.macPrintedFrom", width: 100, searchrules: date_search_rule, searchoptions: search_string_options},
                    {label: 'ETL取值標籤變量1', name: "etlVariable1", jsonmap: "0.etlVariable1", width: 130, searchrules: date_search_rule, searchoptions: search_string_options},
                    {label: 'ETL取值標籤變量1(附加屬性質)', name: "etlVariable1Aff", jsonmap: "0.etlVariable1Aff", width: 130, searchrules: date_search_rule, searchoptions: search_string_options},
                    {label: 'ETL取值標籤變量2', name: "etlVariable2", jsonmap: "0.etlVariable2", width: 130, searchrules: date_search_rule, searchoptions: search_string_options},
                    {label: 'ETL取值標籤變量2(附加屬性質)', name: "etlVariable2Aff", jsonmap: "0.etlVariable2Aff", width: 130, searchrules: date_search_rule, searchoptions: search_string_options},
//                    {label: 'ETL取值標籤變量3', name: "etlVariable3", jsonmap: "0.etlVariable3", width: 130, searchrules: date_search_rule, searchoptions: search_string_options},
//                    {label: 'ETL取值標籤變量3(附加屬性質)', name: "etlVariable3Aff", jsonmap: "0.etlVariable3Aff", width: 130, searchrules: date_search_rule, searchoptions: search_string_options},
                    {label: 'PRE-ASSY', name: "preAssy_id", jsonmap: "0.preAssy.id", formatter: selectOptions["preAssy_func"], width: 100, searchrules: {required: true}, searchoptions: search_string_options},
                    {label: 'BAB_FLOW', name: "flowByBabFlowId_id", jsonmap: "0.flowByBabFlowId.id", formatter: selectOptions["bab_flow_func"], width: 100, searchrules: {required: true}, searchoptions: search_string_options},
                    {label: 'TEST_FLOW', name: "flowByTestFlowId_id", jsonmap: "0.flowByTestFlowId.id", formatter: selectOptions["test_flow_func"], width: 100, searchrules: {required: true}, searchoptions: search_string_options},
                    {label: 'PACKING_FLOW', name: "flowByPackingFlowId_id", jsonmap: "0.flowByPackingFlowId.id", formatter: selectOptions["pkg_flow_func"], width: 140, searchrules: {required: true}, searchoptions: search_string_options},
                    {label: 'PART-LINK', name: "partLink", jsonmap: "0.partLink", width: 100, searchrules: number_search_rule, searchoptions: search_string_options},
                    {label: 'Remark', name: "remark_id", jsonmap: "0.remark.id", width: 100, formatter: selectOptions["remark_func"], searchrules: {required: true}, searchoptions: search_string_options},
                    {label: 'CE', name: "ce", jsonmap: "0.ce", width: 60, searchrules: number_search_rule, searchoptions: search_string_options},
                    {label: 'UL', name: "ul", jsonmap: "0.ul", width: 60, searchrules: number_search_rule, searchoptions: search_string_options},
                    {label: 'ROHS', name: "rohs", jsonmap: "0.rohs", width: 60, searchrules: number_search_rule, searchoptions: search_string_options},
                    {label: 'WEEE', name: "weee", jsonmap: "0.weee", width: 60, searchrules: number_search_rule, searchoptions: search_string_options},
                    {label: 'Made in Taiwan', name: "madeInTaiwan", jsonmap: "0.madeInTaiwan", width: 120, searchrules: number_search_rule, searchoptions: search_string_options},
                    {label: 'FCC', name: "fcc", jsonmap: "0.fcc", width: 60, searchrules: number_search_rule, searchoptions: search_string_options},
                    {label: 'EAC', name: "eac", jsonmap: "0.eac", width: 60, searchrules: number_search_rule, searchoptions: search_string_options},
                    {label: 'KC', name: "kc", jsonmap: "0.kc", width: 60, searchrules: number_search_rule, searchoptions: search_string_options},
                    {label: 'QR code', name: "qrcode", jsonmap: "0.qrcode", width: 60, searchrules: number_search_rule, searchoptions: search_string_options},
                    {label: 'N合1集合箱', name: "nsInOneCollectionBox", jsonmap: "0.nsInOneCollectionBox", width: 100, searchrules: number_search_rule, searchoptions: search_decimal_options},
                    {label: 'SN是否等於SSN', name: "partNoAttributeMaintain", jsonmap: "0.partNoAttributeMaintain", width: 120, searchrules: {required: true}, searchoptions: search_string_options},
                    {label: '啟用料號屬性', name: "labelInformation", jsonmap: "0.labelInformation", width: 120, searchrules: {required: true}, searchoptions: search_string_options},
                    {label: '組裝Check是否收集外部序號', name: "assyCheckSsn", jsonmap: "0.assyCheckSsn", width: 80, searchrules: date_search_rule, searchoptions: search_string_options, editoptions: {defaultValue: '0'}},
                    {label: '掛卡產生客戶序號', name: "ssnOnTag", jsonmap: "0.ssnOnTag", width: 100, searchrules: date_search_rule, searchoptions: search_string_options, editoptions: {defaultValue: '0'}},
                    {label: '客戶序號卡關前綴碼', name: "ssnPrefix", jsonmap: "0.ssnPrefix", width: 100, searchrules: date_search_rule, searchoptions: search_string_options, editoptions: {defaultValue: '0'}},
                    {label: '客戶序號長度設定', name: "ssnLength", jsonmap: "0.ssnLength", width: 80, searchrules: date_search_rule, searchoptions: search_string_options, editoptions: {defaultValue: '0'}},
                    {label: 'OuterLable標準套版選單', name: "labelOuterId", jsonmap: "0.labelOuterId.id", formatter: selectOptions["outlabel_func"], width: 100, searchrules: number_search_rule, searchoptions: search_decimal_options},
                    {label: 'OuterLable標籤名稱定義', name: "labelOuterCustom", jsonmap: "0.labelOuterCustom", width: 100, searchrules: date_search_rule, searchoptions: search_string_options, editoptions: {defaultValue: '0'}},
                    {label: 'CartonLable標準套版選單', name: "labelCartonId", jsonmap: "0.labelCartonId.id", formatter: selectOptions["cartonlabel_func"], width: 100, searchrules: number_search_rule, searchoptions: search_decimal_options},
                    {label: 'CartonLable標籤名稱定義', name: "labelCartonCustom", jsonmap: "0.labelCartonCustom", width: 100, searchrules: date_search_rule, searchoptions: search_string_options, editoptions: {defaultValue: '0'}},
                    {label: 'BigCartonLable標籤名稱定義', name: "labelBigCarton", jsonmap: "0.labelBigCarton", width: 100, searchrules: date_search_rule, searchoptions: search_string_options, editoptions: {defaultValue: '0'}},
                    {label: '2D-標籤變量名稱', name: "label2D", jsonmap: "0.label2D", width: 100, searchrules: date_search_rule, searchoptions: search_string_options, editoptions: {defaultValue: '0'}},
                    {label: '客戶序號標籤名稱定義', name: "labelCustomerSn", jsonmap: "0.labelCustomerSn", width: 100, searchrules: date_search_rule, searchoptions: search_string_options, editoptions: {defaultValue: '0'}},
                    {label: 'AssyInput標籤名稱', name: "labelAssyInput", jsonmap: "0.labelAssyInput", width: 100, searchrules: date_search_rule, searchoptions: search_string_options, editoptions: {defaultValue: '0'}},
                    {label: '標籤變量名稱1', name: "labelVariable1", jsonmap: "0.labelVariable1", width: 100, searchrules: date_search_rule, searchoptions: search_string_options, editoptions: {defaultValue: '0'}},
                    {label: '標籤變量名稱1(附加屬性質)', name: "labelVariable1Aff", jsonmap: "0.labelVariable1Aff", width: 100, searchrules: date_search_rule, searchoptions: search_string_options},
                    {label: '標籤變量名稱2', name: "labelVariable2", jsonmap: "0.labelVariable2", width: 100, searchrules: date_search_rule, searchoptions: search_string_options, editoptions: {defaultValue: '0'}},
                    {label: '標籤變量名稱2(附加屬性質)', name: "labelVariable2Aff", jsonmap: "0.labelVariable2Aff", width: 100, searchrules: date_search_rule, searchoptions: search_string_options},
                    {label: '標籤變量名稱3', name: "labelVariable3", jsonmap: "0.labelVariable3", width: 100, searchrules: date_search_rule, searchoptions: search_string_options, editoptions: {defaultValue: '0'}},
                    {label: '標籤變量名稱3(附加屬性質)', name: "labelVariable3Aff", jsonmap: "0.labelVariable3Aff", width: 100, searchrules: date_search_rule, searchoptions: search_string_options},
                    {label: '標籤變量名稱4', name: "labelVariable4", jsonmap: "0.labelVariable4", width: 100, searchrules: date_search_rule, searchoptions: search_string_options, editoptions: {defaultValue: '0'}},
                    {label: '標籤變量名稱4(附加屬性質)', name: "labelVariable4Aff", jsonmap: "0.labelVariable4Aff", width: 100, searchrules: date_search_rule, searchoptions: search_string_options},
                    {label: '標籤變量名稱5', name: "labelVariable5", jsonmap: "0.labelVariable5", width: 100, searchrules: date_search_rule, searchoptions: search_string_options, editoptions: {defaultValue: '0'}},
                    {label: '標籤變量名稱5(附加屬性質)', name: "labelVariable5Aff", jsonmap: "0.labelVariable5Aff", width: 100, searchrules: date_search_rule, searchoptions: search_string_options},
//                    {label: '標籤變量名稱6', name: "labelVariable6", jsonmap: "0.labelVariable6", width: 100, searchrules: date_search_rule, searchoptions: search_string_options, editoptions: {defaultValue: '0'}},
//                    {label: '標籤變量名稱6(附加屬性質)', name: "labelVariable6Aff", jsonmap: "0.labelVariable6Aff", width: 100, searchrules: date_search_rule, searchoptions: search_string_options},
//                    {label: '標籤變量名稱7', name: "labelVariable7", jsonmap: "0.labelVariable7", width: 100, searchrules: date_search_rule, searchoptions: search_string_options, editoptions: {defaultValue: '0'}},
//                    {label: '標籤變量名稱7(附加屬性質)', name: "labelVariable7Aff", jsonmap: "0.labelVariable7Aff", width: 100, searchrules: date_search_rule, searchoptions: search_string_options},
//                    {label: '標籤變量名稱8', name: "labelVariable8", jsonmap: "0.labelVariable8", width: 100, searchrules: date_search_rule, searchoptions: search_string_options, editoptions: {defaultValue: '0'}},
//                    {label: '標籤變量名稱8(附加屬性質)', name: "labelVariable8Aff", jsonmap: "0.labelVariable8Aff", width: 100, searchrules: date_search_rule, searchoptions: search_string_options},
//                    {label: '標籤變量名稱9', name: "labelVariable9", jsonmap: "0.labelVariable9", width: 100, searchrules: date_search_rule, searchoptions: search_string_options, editoptions: {defaultValue: '0'}},
//                    {label: '標籤變量名稱9(附加屬性質)', name: "labelVariable9Aff", jsonmap: "0.labelVariable9Aff", width: 100, searchrules: date_search_rule, searchoptions: search_string_options},
//                    {label: '標籤變量名稱10', name: "labelVariable10", jsonmap: "0.labelVariable10", width: 100, searchrules: date_search_rule, searchoptions: search_string_options, editoptions: {defaultValue: '0'}},
//                    {label: '標籤變量名稱10(附加屬性質)', name: "labelVariable10Aff", jsonmap: "0.labelVariable10Aff", width: 100, searchrules: date_search_rule, searchoptions: search_string_options},
//                    {label: '標籤變量名稱11', name: "labelVariable11", jsonmap: "0.labelVariable11", width: 100, searchrules: date_search_rule, searchoptions: search_string_options, editoptions: {defaultValue: '0'}},
//                    {label: '標籤變量名稱11(附加屬性質)', name: "labelVariable11AffId", jsonmap: "0.labelVariable11AffId.id", formatter: selectOptions["11Aff_labelVariable_func"], width: 100, searchrules: number_search_rule, searchoptions: search_decimal_options},
//                    {label: '標籤變量名稱12', name: "labelVariable12", jsonmap: "0.labelVariable12", width: 100, searchrules: date_search_rule, searchoptions: search_string_options, editoptions: {defaultValue: '0'}},
//                    {label: '標籤變量名稱12(附加屬性質)', name: "labelVariable12AffId", jsonmap: "0.labelVariable12AffId.id", formatter: selectOptions["12Aff_labelVariable_func"], width: 100, searchrules: number_search_rule, searchoptions: search_decimal_options},
                    {label: 'Packing01標籤名稱', name: "labelPacking1", jsonmap: "0.labelPacking1", width: 100, searchrules: date_search_rule, searchoptions: search_string_options},
                    {label: 'Packing02標籤名稱', name: "labelPacking2", jsonmap: "0.labelPacking2", width: 100, searchrules: date_search_rule, searchoptions: search_string_options},
                    {label: 'Packing03標籤名稱', name: "labelPacking3", jsonmap: "0.labelPacking3", width: 100, searchrules: date_search_rule, searchoptions: search_string_options},
                    {label: 'Packing04標籤名稱', name: "labelPacking4", jsonmap: "0.labelPacking4", width: 100, searchrules: date_search_rule, searchoptions: search_string_options},
                    {label: 'Packing05標籤名稱', name: "labelPacking5", jsonmap: "0.labelPacking5", width: 100, searchrules: date_search_rule, searchoptions: search_string_options},
                    {label: '禮盒總重量(含配件)', name: "weight", jsonmap: "0.weight", width: 120, searchrules: {required: true}, searchoptions: search_decimal_options},
                    {label: '禮盒總重量(附加屬性質)', name: "weightAff", jsonmap: "0.weightAff", width: 120, searchrules: {required: true}, searchoptions: search_decimal_options},
                    {label: '整箱總重量誤差值', name: "tolerance", jsonmap: "0.tolerance", width: 120, searchrules: {required: true}, searchoptions: search_decimal_options},
                    {label: '專案機種出貨棧板需求', name: "shippingPallet", jsonmap: "0.shippingPallet", width: 80, searchrules: number_search_rule, searchoptions: search_decimal_options},
                    {label: 'A膠溶劑量', name: "materialVolumeA", jsonmap: "0.materialVolumeA", width: 100, searchrules: number_search_rule, searchoptions: search_decimal_options},
                    {label: 'B膠溶劑量', name: "materialVolumeB", jsonmap: "0.materialVolumeB", width: 100, searchrules: number_search_rule, searchoptions: search_decimal_options},
                    {label: '前置時間', name: "assyLeadTime", jsonmap: "0.assyLeadTime", width: 80, searchrules: number_search_rule, searchoptions: search_decimal_options},
                    {label: '測試工時', name: "test", jsonmap: "0.test", width: 80, searchrules: number_search_rule, searchoptions: search_decimal_options}
//                    ,{label: '工時細分', name: "splitFlag", jsonmap: "0.splitFlag", width: 60, searchrules: number_search_rule, searchoptions: search_string_options}
                    //{label: '自動化人機協作', width: 200, name: "hrcValues", jsonmap: "0.hrcValues", index: "hrcValues", align: 'center'}
                ],
                cmTemplate: {
                    cellattr: function (rowId, val, rawObject, cm, rdata) {
                        var arrColName = cm.name.split('_');
                        if (rawObject[3].includes(arrColName[0])) {
                            return 'class="highLight"';
                        }
                    }
                },
                rowNum: 100,
                rowList: [100, 200, 500, 1000],
                pager: '#pager',
                viewrecords: true,
                autowidth: true,
                shrinkToFit: false,
                hidegrid: true,
                stringResult: true,
                multiselect: true,
                multiPageSelection: true,
                jsonReader: {
                    root: "rows",
                    page: "page",
                    total: "total",
                    records: "records",
                    repeatitems: false
                },
                beforeSelectRow: function (rowid, e) {
                    e.preventDefault();
                },
                onSelectRow: function (rowId, status, e) {
                    var gridSelRow = grid.getGridParam('selrow');
                    var s;
                    s = grid.getGridParam('selarrrow');
                    if (!s || !s[0]) {
                        grid.resetSelection();
                        lastsel = null;
                        return;
                    }
                    var selected = $.inArray(rowId, s) >= 2;
                    if (rowId && rowId !== lastsel && selected) {

                        if (lastsel)
                            grid.setSelection(lastsel, false);
                    }
                    lastsel = rowId;
                },
                beforeProcessing: function (data) {
                    //Generate pk by jqgrid because database only provide cpk(REV & worktime_id).
                    var arr = data.rows;
                    for (var i = 0; i < arr.length; i++) {
                        var innerData = arr[i];
                        innerData[0].cpk = $.jgrid.randId();
                    }
                },
                navOptions: {reloadGridOptions: {fromServer: true}},
                caption: "Worktime_AUD",
                height: 450,
                sortname: 'REVTSTMP', sortorder: 'desc',
                error: function (xhr, ajaxOptions, thrownError) {
                    alert("Ajax Error occurred\n"
                            + "\nstatus is: " + xhr.status
                            + "\nthrownError is: " + thrownError
                            + "\najaxOptions is: " + ajaxOptions
                            );
                }
            });
            $("#cb_" + grid[0].id).hide();
            grid.jqGrid('setFrozenColumns');
        }
    });
</script>

<div id="flow-content">
    <h4>大表版本歷史紀錄查詢</h4>
    <div class="form-inline">
        <input type="text" id="id" class="form-control" placeholder="id" />
        <input type="text" id="modelName" class="form-control" placeholder="modelName" />
        <input type="text" id="version" class="form-control" placeholder="version" style="display: none"/>
        <input type="text" id="sD" name="startDate" placeholder="startDate" class="form-control" />
        <input type="text" id="eD" name="endDate" placeholder="endDate" class="form-control" />
        <input type="button" id="send" class="form-control" value="send" />
        <h5 class="form-control alert">※id or modelName or 日期 不指定請留白</h5>
    </div>
    <table id="list"></table> 
    <div id="pager"></div>
</div>