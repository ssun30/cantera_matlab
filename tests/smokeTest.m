classdef smokeTest < matlab.unittest.TestCase
    %SMOKETEST Smoke tests for the packaged Cantera MATLAB toolbox.
    %
    % Cantera is loaded in-process, the toolbox's main mode. Set
    % CANTERA_MATLAB_TEST_EXECUTION_MODE to "outofprocess" to test the fallback
    % mode instead. Once loaded in-process, Cantera stays loaded until MATLAB
    % exits, so all tests share a single load.

    properties
        ToolboxRoot string
        ExpectedCanteraVersion string
        ExecutionMode string
    end

    methods (TestClassSetup)
        function setUpToolbox(testCase)
            testCase.ToolboxRoot = string(getenv("CANTERA_MATLAB_TOOLBOX_ROOT"));
            testCase.ExpectedCanteraVersion = inferExpectedCanteraVersion();

            testCase.assertNotEmpty(testCase.ToolboxRoot, ...
                "CANTERA_MATLAB_TOOLBOX_ROOT must be set before running smokeTest.");

            testCase.assertTrue(isfolder(testCase.ToolboxRoot), ...
                "Toolbox root does not exist: " + testCase.ToolboxRoot);

            testCase.assertTrue(isfolder(fullfile(testCase.ToolboxRoot, "+ct")), ...
                "Toolbox root does not contain +ct: " + testCase.ToolboxRoot);

            testCase.assertTrue(isfolder(fullfile(testCase.ToolboxRoot, "+ct", "+impl", "ctMatlab")), ...
                "Built interface folder +ct/ctMatlab does not exist. Run ctBuildInterface first.");

            oldPath = path;
            testCase.addTeardown(@() path(oldPath));
            addpath(genpath(testCase.ToolboxRoot));
            addpath(fullfile(testCase.ToolboxRoot, "+ct", "+impl", "ctMatlab"));

            testCase.ExecutionMode = inferExecutionMode();
            ct.load(testCase.ExecutionMode);
            testCase.addTeardown(@unloadOutOfProcess);
        end
    end

    methods (Test)
        function testLoad(testCase)
            testCase.verifyTrue(ct.isLoaded, "Cantera is not loaded.");
            testCase.verifyEqual(string(ct.executionMode), testCase.ExecutionMode, ...
                "Cantera is not loaded in the requested execution mode.");
        end

        function testVersion(testCase)
            actualVersion = string(ct.version());

            testCase.verifyNotEmpty(actualVersion, ...
                "ct.version returned an empty value.");

            testCase.verifyMatches(actualVersion, "^\d+\.\d+\.\d+", ...
                "Expected ct.version to be a semantic version, but got '" + ...
                actualVersion + "'.");
            if testCase.ExpectedCanteraVersion ~= ""
                testCase.verifyTrue( ...
                    startsWith(actualVersion, testCase.ExpectedCanteraVersion), ...
                    "Expected ct.version to start with '" + ...
                    testCase.ExpectedCanteraVersion + "', but got '" + ...
                    actualVersion + "'.");
            end
        end

        function testCreateSolution(testCase)
            gas = ct.Solution("gri30.yaml");

            testCase.verifyClass(gas, "ct.Solution");
        end
    end
end

function version = inferExpectedCanteraVersion()
    version = strip(string(getenv("EXPECTED_CANTERA_VERSION")));

    if startsWith(version, "v")
        version = extractAfter(version, 1);
    end
end

function mode = inferExecutionMode()
    mode = strip(string(getenv("CANTERA_MATLAB_TEST_EXECUTION_MODE")));

    if mode == ""
        mode = "inprocess";
    end
end

function unloadOutOfProcess()
    % Cantera loaded in-process cannot be unloaded until MATLAB exits.
    if ct.isLoaded && ct.executionMode == "outofprocess"
        ct.unload();
    end
end
