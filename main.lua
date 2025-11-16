--[[
  Simple 3-Lane Runner Game for LÖVE (love2d)

  Controls:
  - Left Arrow: Move to the left lane
  - Right Arrow: Move to the right lane
  - R: Restart the game after a game over
]]

-- Fixed virtual resolution for the game
VIRTUAL_WIDTH = 480
VIRTUAL_HEIGHT = 800

-- Game state variables
local player = {}
local obstacles = {}

-- Variables for scaled dimensions
local playerWidth, playerHeight
local obstacleWidth, obstacleHeight
local playerScale, obstacleScale
local backgroundScaleX, backgroundScaleY

local playerImage
local obstacleImage
local backgroundImage

local lanes = {}
local score = 0
local gameOver = false
local obstacleSpeed = 250
local spawnTimer = 0
local spawnInterval = 1.2 -- Time in seconds between obstacle spawns

-- Function to check for collision between two rectangles (AABB)
function checkCollision(a, b)
    return a.x < b.x + b.width and
           a.x + a.width > b.x and
           a.y < b.y + b.height and
           a.y + a.height > b.y
end

-- Function to reset the game to its initial state
function resetGame()
    -- Reset player
    player.lane = 2 -- Start in the middle lane
    player.width = playerWidth
    player.height = playerHeight
    player.y = VIRTUAL_HEIGHT - player.height - 20
    player.x = lanes[player.lane]

    -- Define hitbox insets to make the collision box smaller than the sprite
    player.hitbox_inset_x = 10 -- Shrink by 10 pixels from the left and right
    player.hitbox_inset_y = 5  -- Shrink by 5 pixels from the top and bottom


    -- Reset game state
    obstacles = {}
    score = 0
    gameOver = false
    spawnTimer = 0
    obstacleSpeed = 250
end

-- love.load() is called once at the very beginning
function love.load()
    -- Set up the window and scaling
    love.window.setMode(VIRTUAL_WIDTH, VIRTUAL_HEIGHT, {
        resizable = true,
        vsync = true
    })
    love.window.setTitle("3-Lane Runner")

    -- Load images (make sure these files exist in your game's directory)
    -- You can create your own 'player.png', 'obstacle.png', and 'background.png'
    playerImage = love.graphics.newImage('player.png')
    obstacleImage = love.graphics.newImage('obstacle.png')
    backgroundImage = love.graphics.newImage('background.png')

    -- Define desired widths and calculate scale factors
    local desiredPlayerWidth = 60
    local desiredObstacleWidth = 70

    playerScale = desiredPlayerWidth / playerImage:getWidth()
    obstacleScale = desiredObstacleWidth / obstacleImage:getWidth()

    -- Store scaled dimensions
    playerWidth = playerImage:getWidth() * playerScale
    playerHeight = playerImage:getHeight() * playerScale
    obstacleWidth = obstacleImage:getWidth() * obstacleScale
    obstacleHeight = obstacleImage:getHeight() * obstacleScale

    -- Calculate the center x-position for each of the 3 lanes
    local laneWidth = VIRTUAL_WIDTH / 3
    lanes[1] = (laneWidth / 2) - (playerWidth / 2) -- Lane 1 (left)
    lanes[2] = (VIRTUAL_WIDTH / 2) - (playerWidth / 2) -- Lane 2 (middle)
    lanes[3] = VIRTUAL_WIDTH - (laneWidth / 2) - (playerWidth / 2) -- Lane 3 (right)

    -- Initialize and set up the game
    resetGame()
end

-- love.update() is called continuously
function love.update(dt)
    if gameOver then
        return -- Don't update the game if it's over
    end

    -- Increase score over time
    score = score + 10 * dt

    -- Gradually increase obstacle speed to make the game harder
    obstacleSpeed = obstacleSpeed + 2 * dt

    -- Handle obstacle spawning
    spawnTimer = spawnTimer + dt
    if spawnTimer > spawnInterval then
        spawnTimer = 0

        -- Create a new obstacle
        local obstacle = {}
        obstacle.width = obstacleWidth
        obstacle.height = obstacleHeight
        obstacle.y = -obstacle.height -- Start just above the screen
        
        -- Assign a random lane
        local randomLane = math.random(1, 3)
        obstacle.x = lanes[randomLane] + (playerWidth - obstacleWidth) / 2
        
        table.insert(obstacles, obstacle)
    end

    -- Update obstacle positions and check for collisions
    for i = #obstacles, 1, -1 do
        local o = obstacles[i]
        o.y = o.y + obstacleSpeed * dt

        -- Create a smaller, more accurate hitbox for the player for collision detection
        local playerHitbox = {
            x = player.x + player.hitbox_inset_x,
            y = player.y + player.hitbox_inset_y,
            width = player.width - (player.hitbox_inset_x * 2),
            height = player.height - (player.hitbox_inset_y * 2)
        }

        -- Check for collision using the player's refined hitbox
        if checkCollision(playerHitbox, o) then
            gameOver = true
        end

        -- Remove obstacles that have moved off-screen
        if o.y > VIRTUAL_HEIGHT then
            table.remove(obstacles, i)
        end
    end
end

-- love.keypressed() is called when a key is pressed
function love.keypressed(key)
    if gameOver then
        if key == "r" then
            resetGame() -- Restart the game
        end
        return
    end

    -- Player movement
    if key == "left" then
        player.lane = math.max(1, player.lane - 1) -- Move left, but not past lane 1
    elseif key == "right" then
        player.lane = math.min(3, player.lane + 1) -- Move right, but not past lane 3
    end

    -- Update player's x position based on the current lane
    player.x = lanes[player.lane]
end

-- love.draw() is called continuously to draw everything
function love.draw()
    -- Draw background
    love.graphics.draw(backgroundImage, 0, 0, 0, VIRTUAL_WIDTH / backgroundImage:getWidth(), VIRTUAL_HEIGHT / backgroundImage:getHeight())

    -- Draw player
    love.graphics.draw(playerImage, player.x, player.y, 0, playerScale, playerScale)

    -- Draw obstacles
    for i, o in ipairs(obstacles) do
        love.graphics.draw(obstacleImage, o.x, o.y, 0, obstacleScale, obstacleScale)
    end

    -- Draw UI (Score)
    love.graphics.setColor(1, 1, 1) -- White
    love.graphics.setFont(love.graphics.newFont(30))
    love.graphics.print("Score: " .. math.floor(score), 10, 10)

    -- Draw Game Over screen
    if gameOver then
        love.graphics.setColor(1, 1, 1, 0.8)
        love.graphics.rectangle("fill", 0, VIRTUAL_HEIGHT / 4, VIRTUAL_WIDTH, VIRTUAL_HEIGHT / 2)

        love.graphics.setColor(0, 0, 0)
        love.graphics.setFont(love.graphics.newFont(50))
        love.graphics.printf("Game Over", 0, VIRTUAL_HEIGHT / 2 - 60, VIRTUAL_WIDTH, "center")
        
        love.graphics.setFont(love.graphics.newFont(24))
        love.graphics.printf("Final Score: " .. math.floor(score), 0, VIRTUAL_HEIGHT / 2, VIRTUAL_WIDTH, "center")
        
        love.graphics.setFont(love.graphics.newFont(20))
        love.graphics.printf("Press 'R' to Restart", 0, VIRTUAL_HEIGHT / 2 + 40, VIRTUAL_WIDTH, "center")
    end
end