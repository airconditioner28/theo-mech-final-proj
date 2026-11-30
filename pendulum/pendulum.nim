echo "Running..."

import ggplotnim, numericalnim, std / [math, sequtils], arraymancer
# import std / [math, sequtils]
# import numericalnim, ggplotnim, ggplotnim/ggplot_vega, benchy, arraymancer

echo "Imported everything successfully..."

# Define parameters alpha = l/a and gamma = M/m
# Pack your constants into NumContext
var ctx = newNumContext[Tensor[float], float]()
ctx.fValues["mu"] = 1.5
ctx.fValues["gamma"] = 0.2

# Define second derivatives d^2(phi)/dt^2 and d(theta)/dt
proc phiDoubleDot(t: float, u: Tensor[float], ctx: NumContext[Tensor[float], float]): float = 
  let mu = ctx.fvalues["mu"]
  let gamma = ctx.fvalues["gamma"]
  # Define expressions
  let theta = u[0]
  let phi = u[1]
  let thetaDot = u[2]
  let phiDot = u[3]
  let pigpen = 1.0 / ((1.0 / 3.0) + mu)
  let snoopy = sin(theta + phi)
  let charlie = cos(theta + phi)
  let peppermintPatty = (3 / 2) - mu * charlie^2 * pigpen  # denominator
  let tapiocaPudding = pigpen * (mu * phiDot^2 * snoopy * charlie + gamma * sin(theta) * charlie)  # numerator 1
  let schroeder = gamma * thetaDot^2 * snoopy + sin(theta)  # numerator 2
  result = - (tapiocaPudding + schroeder) / peppermintPatty

proc thetaDoubleDot(t: float, u: Tensor[float], ctx: NumContext[Tensor[float], float]): float =
  let mu = ctx.fvalues["mu"]
  let gamma = ctx.fvalues["gamma"]
  # Define expressions
  let theta = u[0]
  let phi = u[1]
  let thetaDot = u[2]
  let phiDot = u[3]
  let pigpen = 1.0 / ((1.0 / 3.0) + mu)
  let snoopy = sin(theta + phi)
  let charlie = cos(theta + phi)
  result = pigpen * (mu * gamma * charlie * phiDoubleDot(t, u, ctx) - mu * gamma * phiDot^2 * snoopy - sin(theta))

proc du(t: float, u: Tensor[float], ctx: NumContext[Tensor[float], float]): Tensor[float] =
  let mu = ctx.fvalues["mu"]
  let gamma = ctx.fvalues["gamma"]
  # Define expressions
  let theta = u[0]
  let phi = u[1]
  let thetaDot = u[2]
  let phiDot = u[3]
  # Return du as derivative of state vector
  # result = @[@[thetaDot], @[phiDot], @[thetaDoubleDot(t, u, ctx)], @[phiDoubleDot(t, u, ctx)]].toTensor
  result = [thetaDot, phiDot, thetaDoubleDot(t, u, ctx), phiDoubleDot(t, u, ctx)].toTensor()

echo "Functions defined successfully..."

let t0 = 0.0
let tEnd = 10.0
# let u0 = @[@[0.0], @[1.0], @[2.0], @[3.0]].toTensor                  # Initial angle theta(0)
let u0 = [0.0, 1.0, 2.0, 3.0].toTensor() 
let tspan = linspace(t0, tEnd, 100)
let odeOptions = newODEoptions(tStart = t0)

let (t, u) = solveOde(du, u0, tspan, odeOptions, ctx=ctx, integrator="tsit54")
# let (t, y) = solveOde(dv, y0, tspan, odeOptions, ctx=ctx, integrator="tsit54")
echo "Final state vector: ", u[^1][0], ", ", u[^1][1], ", ", u[^1][2], ", ", u[^1][3]

# var df = toDf(t, u)
# df = df.gather(["y"], key="Class", value="")
# ggplot(df, aes("t", "y", color="Class")) +
#   geom_line() +
#   ggtitle("Tsit54 Solution") +
#   ggvega("images/tsit54_solution.html", show = false)

# # Define the derivative d(theta)/dt
# # Notice `y` is simply renamed to `theta`, and both type parameters are `float`
# proc dTheta(t: float, theta: float, ctx: NumContext[float, float]): float =
#   let alpha = ctx.fValues["alpha"]
#   let epsilon = ctx.fValues["epsilon"]
  
#   # Replace this right-hand side with your actual function f(t, theta)
#   result = alpha + epsilon * sin(theta - t)

# # Pack your constants into NumContext
# var ctx = newNumContext[float, float]()
# ctx.fValues["alpha"] = 1.5
# ctx.fValues["epsilon"] = 0.2

# # Set up initial conditions and time span
# let t0 = 0.0
# let tEnd = 10.0
# let theta0 = 0.0                  # Initial angle theta(0)
# let tspan = linspace(t0, tEnd, 100)
# let odeOptions = newODEoptions(tStart = t0)

# # Run the solver, passing `ctx` explicitly
# let (t, theta) = solveOde(dTheta, theta0, tspan, odeOptions, ctx = ctx, integrator = "tsit54")

# echo "Final theta: ", theta[^1]


# # proc thetaDoubleDot(t: float, alpha: float, epsilon: float, theta: float): float =
# #   -alpha * sin(theta) - epsilon * (sin(theta - 2*PI*t) + sin(theta + 2*PI*t))

# # proc theta(t: float, alpha: float, epsilon: float, theta: float): float = 
# #   let t0 = 0.0
# #   let tEnd = 10.0
# #   let thetaDot0 = 0.1 # initial condition
# #   let theta0: float64 = 0.2
# #   let tspan = linspace(t0, tEnd, 20)
# #   let odeOptions = newODEoptions(tStart = t0)
# #   let (t, thetaDot) = solveOde(dy, y0, tspan, odeOptions, integrator="tsit54")

# # proc theta(a, b: float) = 
# #   discard