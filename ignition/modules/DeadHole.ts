import { buildModule } from "@nomicfoundation/hardhat-ignition/modules";

export default buildModule("DeadHoleModule", (m) => {
  const deadHole = m.contract("DeadHole", []);

  return { deadHole };
});
