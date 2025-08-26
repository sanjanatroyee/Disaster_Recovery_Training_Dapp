const DisasterRecoveryTraining = artifacts.require("DisasterRecoveryTraining");

module.exports = function(deployer) {
  deployer.deploy(DisasterRecoveryTraining);
};