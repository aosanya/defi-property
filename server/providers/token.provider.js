const jwt = require("jsonwebtoken");

const secretKey =
  process.env.JWT_SECRET || require("../config/config").secretKey;

const generateToken = (payload, expiresIn = "8h") => {
  return jwt.sign(payload, secretKey, { algorithm: "HS256", expiresIn });
};

const verifyToken = (token) => {
  return jwt.verify(token, secretKey, { algorithms: ["HS256"] });
};

module.exports = { generateToken, verifyToken };
